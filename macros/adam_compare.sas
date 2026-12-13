/*******************************************************************************
| Macro Name    : adam_compare.sas
| SAS Version   : SAS 9.4
| Macro Version : 1.11.0
| Created By    : Sapling
| Date          : 13DEC2026
| License       : Commercial, DataStep Labs (see LICENSE)
|
| Macro Purpose : Compares specified columns of two independent data sets by a
|                 complete unique key. Returns a result for each key, including
|                 missing or duplicate keys and records present on just one
|                 side. Numeric values use an absolute tolerance. Character and
|                 special missing values compare exactly under SAS equality.
|                 Two empty inputs fail.
| Procedure     : PROC SORT, DATA step, MERGE
| Proven        : Synthetic cases with expected results, ran on SAS 9.4 M9,
|                 13DEC2026
|
| Input Parameters :
|
| Name        Description                                         Default
|-------------------------------------------------------------------------------
| data        Production data set                                 Required
| from        Independently programmed reference data set         Required
| by          Complete keys in matching order, separated by       Required
|             blanks
| vars        Analysis variables to check, excluding the keys     Required
| tol         Absolute numeric tolerance, zero means exact        0
| out         A separate output data set                          Required
| debug       yes: keep the work data sets _adam_compare_*        no
|-------------------------------------------------------------------------------
|
| Output        : OUT: a data set with the key, NPROD, NREF, QCSTATUS and
|                 QCISSUE. A value mismatch gives one row per differing
|                 variable with QCVAR, QCPROD and QCREF. Use only a newly
|                 completed result. Any FAIL requires investigation.
|
| Example:
|
 DATA ex_prod;
   usubjid = '01';
   count   = 3;
   OUTPUT;
   usubjid = '02';
   count   = 6;
   OUTPUT;
 RUN;
 DATA ex_ref;
   usubjid = '01';
   count   = 4;
 RUN;
 * Identify the changed count and the missing second subject.;
 %adam_compare(
      data = work.ex_prod
    , from = work.ex_ref
    , by   = usubjid
    , vars = count
    , out  = ex_diffs
 )
|
|-------------------------------------------------------------------------------
| Change Log :
| Date        Programmer   Description
|-------------------------------------------------------------------------------
| 13-DEC-2026 Sapling      1.11.0: initial version.
|
*******************************************************************************/
%MACRO adam_compare(
     data  =             /* Production data set */
   , from  =             /* Independently programmed reference data set */
   , by    =             /* Complete keys in matching order */
   , vars  =             /* Analysis variables to check, excluding the keys */
   , tol   = 0           /* Absolute numeric tolerance, zero means exact */
   , out   =             /* A separate output data set */
   , debug = no          /* yes: keep the work data sets _adam_compare_* */
) / DES = 'Check a result independently by unique keys and values';
  %LOCAL t0 invalid keys n last a b i j v ia ib ty seen la lb chars types ren rc ref;
  %LET t0 = %_spl_begin(adam_compare);

  /* Step 1: the parameters and input columns */
  %IF not %_spl_need(adam_compare, data from by vars out) %THEN %RETURN;
  %IF not %_spl_oneof(adam_compare, debug, yes no) %THEN %RETURN;
  %IF not %_spl_adwork(adam_compare, &out.) %THEN %RETURN;
  %IF not %_spl_need(adam_compare, tol) %THEN %RETURN;
  %IF not %_spl_adam(adam_compare, &data., _vars=&by. &vars., _out=&out.,
    _new=qcstatus qcissue qcvar qcprod qcref nprod nref) %THEN %RETURN;
  %IF not %_spl_adam(adam_compare, &from., _vars=&by. &vars., _out=&out.) %THEN %RETURN;

  /* Step 2: require like types, a usable tolerance and nonoverlapping names */
  %LET invalid = 0;
  %LET keys    = %SYSFUNC(COUNTW(&by., %STR( )));
  %LET n       = %SYSFUNC(COUNTW(&vars., %STR( )));
  %LET last    = %SCAN(&by., -1, %STR( ));
  DATA _NULL_;
    _sa_tol = INPUT(DEQUOTE(%_spl_quote(tol)), ?? BEST32.);
    IF _sa_tol < 0 OR LENGTH(DEQUOTE(%_spl_quote(tol))) > 32 OR NOT
       PRXMATCH('/^(\d+(\.\d*)?|\.\d+)([Ee][+-]?\d+)?$/', STRIP(DEQUOTE(%_spl_quote(tol)))) THEN
      CALL SYMPUTX('invalid', 1, 'L');
  RUN;
  %LET a = %SYSFUNC(OPEN(&data., I));
  %LET b = %SYSFUNC(OPEN(&from., I));
  %DO i = 1 %TO %EVAL(&keys. + &n.);
    %LET v  = %SCAN(&by. &vars., &i., %STR( ));
    %LET ia = %SYSFUNC(VARNUM(&a., &v.));
    %LET ib = %SYSFUNC(VARNUM(&b., &v.));
    %LET ty = %SYSFUNC(VARTYPE(&a., &ia.));
    %IF &ty. ne %SYSFUNC(VARTYPE(&b., &ib.)) %THEN %LET invalid = 1;
    %IF %INDEX(%STR( )&seen.%STR( ), %STR( )%UPCASE(&v.)%STR( )) %THEN %LET invalid = 1;
    %LET seen = &seen. %UPCASE(&v.);
    %IF &i. <= &keys. %THEN %DO;
      %IF &ty. = C %THEN %DO;
        %LET la    = %SYSFUNC(VARLEN(&a., &ia.));
        %LET lb    = %SYSFUNC(VARLEN(&b., &ib.));
        %LET chars = &chars. &v. $%SYSFUNC(MAX(&la., &lb.));
      %END;
      %ELSE %LET chars = &chars. &v. 8;
    %END;
    %ELSE %DO;
      %LET j     = %EVAL(&i. - &keys.);
      %LET types = &types. &ty.;
      %LET ren   = &ren. &v.=_sa_ref&j.;
    %END;
  %END;
  %LET rc = %SYSFUNC(CLOSE(&a.));
  %LET rc = %SYSFUNC(CLOSE(&b.));
  %IF &invalid. %THEN %DO;
    %PUT %STR(ERR)OR: [adam_compare] incompatible by=, vars= or tol=;
    %PUT %STR(ERR)OR: [adam_compare]   fix: use distinct names, like types and nonnegative tol=.;
    %RETURN;
  %END;

  /* Step 3: reduce to one row per key and retain both counts */
  PROC SORT DATA=&data.(KEEP=&by. &vars.) OUT=_adam_compare_prod; BY &by.; RUN;
  %IF &syserr. > 4 %THEN %GOTO finish;
  PROC SORT DATA=&from.(KEEP=&by. &vars.) OUT=_adam_compare_ref; BY &by.; RUN;
  %IF &syserr. > 4 %THEN %GOTO finish;
  DATA _adam_compare_a;
    SET _adam_compare_prod;
    BY &by.;
    IF first.&last. THEN nprod = 0;
    nprod + 1;
    IF last.&last.;
  RUN;
  DATA _adam_compare_b;
    SET _adam_compare_ref(RENAME=(&ren.));
    BY &by.;
    IF first.&last. THEN nref = 0;
    nref + 1;
    IF last.&last.;
  RUN;

  /* Step 4: a row lost on either side cannot pass by omission */
  DATA &out.(COMPRESS=yes);
    LENGTH qcstatus $4 qcissue $24 qcvar $32 qcprod qcref $32767;
    %IF %LENGTH(&chars.) %THEN %DO;
      LENGTH &chars.;
    %END;
    IF _N_ = 1 AND _sa_np = 0 AND _sa_nr = 0 THEN DO;
      nprod    = 0;
      nref     = 0;
      qcstatus = 'FAIL';
      qcissue  = 'EMPTY_INPUTS';
      OUTPUT;
      STOP;
    END;
    IF 0 THEN SET _adam_compare_a nobs = _sa_np;
    IF 0 THEN SET _adam_compare_b nobs = _sa_nr;
    MERGE _adam_compare_a _adam_compare_b;
    BY &by.;
    nprod    = COALESCE(nprod, 0);
    nref     = COALESCE(nref, 0);
    qcstatus = 'FAIL';
         IF CMISS(OF &by.)        THEN qcissue = 'MISSING_KEY';
    ELSE IF nprod > 1 OR nref > 1 THEN qcissue = 'DUPLICATE_KEY';
    ELSE IF nprod = 0             THEN qcissue = 'REFERENCE_ONLY';
    ELSE IF nref = 0              THEN qcissue = 'PRODUCTION_ONLY';
    IF NOT MISSING(qcissue) THEN OUTPUT;
    ELSE DO;
      %DO i = 1 %TO &n.;
        %LET v   = %SCAN(&vars., &i., %STR( ));
        %LET ref = _sa_ref&i.;
        %IF %SCAN(&types., &i.) = N %THEN %DO;
          IF NMISS(&v., &ref.) THEN _sa_diff = IFN(&v. NE &ref., 1, 0);
          ELSE                      _sa_diff = IFN(ABS(&v. - &ref.) > &tol., 1, 0);
          IF _sa_diff THEN DO;
            qcprod = STRIP(PUT(&v., BEST32.));
            qcref  = STRIP(PUT(&ref., BEST32.));
        %END;
        %ELSE %DO;
          IF &v. NE &ref. THEN DO;
            qcprod = &v.;
            qcref  = &ref.;
        %END;
        qcvar   = "%UPCASE(&v.)";
        qcissue = 'VALUE';
        OUTPUT;
        END;
      %END;
      IF MISSING(qcissue) THEN DO;
        qcstatus = 'PASS';
        OUTPUT;
      END;
    END;
    KEEP &by. nprod nref qcstatus qcissue qcvar qcprod qcref;
  RUN;

  /* Step 5: keep intermediate data only on request */
  %finish:
  %IF %UPCASE(&debug.) ne YES %THEN %DO;
    PROC DATASETS LIBRARY=work NOLIST NOWARN;
      DELETE _adam_compare_:;
    QUIT;
  %END;
  %_spl_end(adam_compare, &t0., &debug.)
%MEND adam_compare;
