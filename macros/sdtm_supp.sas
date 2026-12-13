/*******************************************************************************
| Macro Name    : sdtm_supp.sas
| SAS Version   : SAS 9.4
| Macro Version : 1.11.0
| Created By    : Sapling
| Date          : 13DEC2026
| License       : Commercial, DataStep Labs (see LICENSE)
|
| Macro Purpose : Adds selected character qualifiers from a SUPP domain by
|                 study and subject, with an optional numeric parent sequence.
|                 Requires one parent per key. A missing qualifier stays blank.
|                 Duplicate or orphan values and name collisions stop the call.
| Procedure     : PROC SORT, DATA step, MERGE
| Proven        : Synthetic cases with expected results, ran on SAS 9.4 M9,
|                 13DEC2026
|
| Input Parameters :
|
| Name        Description                                         Default
|-------------------------------------------------------------------------------
| data        Parent domain such as DM or AE                      Required
| from        SUPP data with RDOMAIN, IDVAR, IDVARVAL, QNAM and   Required
|             QVAL
| domain      Parent domain code in RDOMAIN                       Required
| idvar       Parent sequence such as aeseq or omit for DM        Optional
| qnam        Space separated QNAM values, each a new column      Required
| out         A separate output data set                          Required
| debug       yes: keep the work data sets _sdtm_supp_*           no
|-------------------------------------------------------------------------------
|
| Output        : OUT: the parent data set in its original order, plus one
|                 character column per requested QNAM. The original parent and
|                 supplemental data remain intact.
|
| Example:
|
 DATA ex_ae;
   studyid = 'DEMO';
   usubjid = '01';
   aeseq   = 7;
 RUN;
 DATA ex_supp;
   studyid  = 'DEMO';
   usubjid  = '01';
   rdomain  = 'AE';
   idvar    = 'AESEQ';
   idvarval = '7';
   qnam     = 'REVIEW';
   qval     = 'Y';
 RUN;
 * Add a supplemental qualifier to its parent event.;
 %sdtm_supp(
      data   = work.ex_ae
    , from   = work.ex_supp
    , domain = AE
    , idvar  = aeseq
    , qnam   = review
    , out    = ex_updated
 )
|
|-------------------------------------------------------------------------------
| Change Log :
| Date        Programmer   Description
|-------------------------------------------------------------------------------
| 13-DEC-2026 Sapling      1.11.0: initial version.
|
*******************************************************************************/
%MACRO sdtm_supp(
     data   =             /* Parent domain such as DM or AE */
   , from   =             /* Source supplemental qualifiers */
   , domain =             /* Parent domain code in RDOMAIN */
   , idvar  =             /* Parent sequence such as aeseq or omit for DM */
   , qnam   =             /* Space separated QNAM values, each a new column */
   , out    =             /* A separate output data set */
   , debug  = no          /* yes: keep the work data sets _sdtm_supp_* */
) / DES = 'Join supplemental qualifiers by parent key';
  %LOCAL t0 invalid n;
  %LET t0 = %_spl_begin(sdtm_supp);

  /* Step 1: the parameters and input columns */
  %IF not %_spl_need(sdtm_supp, data from domain qnam out) %THEN %RETURN;
  %IF not %_spl_oneof(sdtm_supp, debug, yes no) %THEN %RETURN;
  %IF not %_spl_adwork(sdtm_supp, &out.) %THEN %RETURN;
  %IF not %_spl_adam(sdtm_supp, &data., _char=studyid usubjid, _num=&idvar.,
    _new=&qnam., _out=&out.) %THEN %RETURN;
  %IF not %_spl_adam(sdtm_supp, &from., _out=&out.,
    _char=studyid usubjid rdomain idvar idvarval qnam qval) %THEN %RETURN;
  %IF %LENGTH(&domain.) ne 2 OR %SYSFUNC(NOTALPHA(&domain.)) %THEN %DO;
    %PUT %STR(ERR)OR: [sdtm_supp] invalid domain=&domain.;
    %PUT %STR(ERR)OR: [sdtm_supp]   fix: give domain= a two letter code.;
    %RETURN;
  %END;

  /* Step 2: reduce qualifiers to a validated parent key, name and character value */
  %LET invalid = 0;
  %LET n       = %SYSFUNC(COUNTW(&qnam., %STR( )));
  DATA _sdtm_supp_q;
    SET &from.(KEEP=studyid usubjid rdomain idvar idvarval qnam qval);
    IF UPCASE(rdomain) = "%UPCASE(&domain.)" AND NOT MISSING(qnam);
    IF INDEXW("%UPCASE(&qnam.)", STRIP(UPCASE(qnam)), ' ');
    _sa_name = UPCASE(qnam);
    _sa_val  = qval;
    _sa_key  = 0;
    IF CMISS(studyid, usubjid, qval) OR LENGTHN(qval) > 200 THEN CALL SYMPUTX('invalid', 1, 'L');
    %IF %LENGTH(&idvar.) %THEN %DO;
      _sa_key = INPUT(idvarval, ?? BEST32.);
      IF UPCASE(idvar) NE "%UPCASE(&idvar.)" OR MISSING(_sa_key)
         OR LENGTHN(STRIP(idvarval)) > 15 OR NOTDIGIT(STRIP(idvarval)) THEN
        CALL SYMPUTX('invalid', 1, 'L');
    %END;
    %ELSE %DO;
      IF NOT MISSING(idvar) OR NOT MISSING(idvarval) THEN CALL SYMPUTX('invalid', 1, 'L');
    %END;
    KEEP studyid usubjid _sa_key _sa_name _sa_val;
  RUN;
  PROC SORT DATA=_sdtm_supp_q; BY studyid usubjid _sa_key _sa_name; RUN;

  /* Step 3: pivot only names supplied by the caller */
  DATA _sdtm_supp_wide;
    LENGTH &qnam. $200;
    ARRAY _sa_cols[&n.] $ &qnam.;
    RETAIN &qnam.;
    SET _sdtm_supp_q;
    BY studyid usubjid _sa_key _sa_name;
    IF FIRST._sa_key THEN CALL MISSING(OF _sa_cols[*]);
    IF NOT FIRST._sa_name THEN CALL SYMPUTX('invalid', 1, 'L');
    DO _sa_i = 1 TO DIM(_sa_cols);
      IF UPCASE(VNAME(_sa_cols[_sa_i])) = _sa_name THEN _sa_cols[_sa_i] = _sa_val;
    END;
    IF LAST._sa_key;
    KEEP studyid usubjid _sa_key &qnam.;
  RUN;

  /* Step 4: keep all parents, never multiply them */
  DATA _sdtm_supp_parent;
    SET &data.;
    _sa_order = _N_;
    _sa_key   = 0;
    %IF %LENGTH(&idvar.) %THEN %DO;
      _sa_key = &idvar.;
    %END;
  RUN;
  PROC SORT DATA=_sdtm_supp_parent; BY studyid usubjid _sa_key; RUN;
  DATA _sdtm_supp_join;
    %_spl_adkey(_sdtm_supp_parent, _sdtm_supp_wide)
    MERGE _sdtm_supp_parent(IN=_sa_p) _sdtm_supp_wide;
    BY studyid usubjid _sa_key;
    IF NOT _sa_p OR NOT FIRST._sa_key OR CMISS(studyid, usubjid, _sa_key) THEN
      CALL SYMPUTX('invalid', 1, 'L');
  RUN;
  %IF &invalid. OR &syserr. > 4 %THEN %DO;
    %PUT %STR(ERR)OR: [sdtm_supp] duplicate, invalid or unmatched key or value in from=;
    %PUT %STR(ERR)OR: [sdtm_supp]   fix: check IDVAR, IDVARVAL and one value per parent and QNAM.;
    %GOTO finish;
  %END;
  PROC SORT DATA=_sdtm_supp_join OUT=&out.(DROP=_sa_:); BY _sa_order; RUN;

  /* Step 5: keep intermediate data only on request */
  %finish:
  %IF %UPCASE(&debug.) ne YES %THEN %DO;
    PROC DATASETS LIBRARY=work NOLIST NOWARN;
      DELETE _sdtm_supp_:;
    QUIT;
  %END;
  %_spl_end(sdtm_supp, &t0., &debug.)
%MEND sdtm_supp;
