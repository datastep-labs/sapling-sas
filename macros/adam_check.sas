/*******************************************************************************
| Macro Name    : adam_check.sas
| SAS Version   : SAS 9.4
| Macro Version : 1.11.0
| Created By    : Sapling
| Date          : 13DEC2026
| License       : Commercial, DataStep Labs (see LICENSE)
|
| Macro Purpose : Checks structural invariants of the single period data sets
|                 produced by this library. Reviews keys, treatment order,
|                 observed source uniqueness, parameter maps, relative days and
|                 optional baseline and visit controls. These focused checks
|                 supplement study rules and a full conformance review.
| Procedure     : PROC SORT, DATA step, MERGE
| Proven        : Synthetic cases with expected results, ran on SAS 9.4 M9,
|                 13DEC2026
|
| Input Parameters :
|
| Name        Description                                         Default
|-------------------------------------------------------------------------------
| data        The analysis data set to check                      Required
| kind        ADSL, BDS for numeric, BDSC for character or ADAE   Required
| changes     yes: check numeric BASE, ABLFL, CHG and PCHG        no
| visitqc     yes: check visit assignment and ANL01FL             no
| out         A separate output data set                          Required
| debug       yes: keep the work data sets _adam_check_*          no
|-------------------------------------------------------------------------------
|
| Output        : OUT: a data set with STUDYID, USUBJID, QCROW (input row),
|                 QCSTATUS and QCISSUE. Each failing record lists the issues to
|                 investigate. No input rows is a failure. Missing or mistyped
|                 required columns stop the call.
|
| Example:
|
 DATA ex_check;
   studyid = 'DEMO';
   usubjid = '01';
   subjid  = '01';
   siteid  = 'A';
   age     = 61;
   ageu    = 'YEARS';
   sex     = 'F';
   race    = 'ASIAN';
   arm     = 'Active';
   trt01p  = arm;
   trt01a  = arm;
   trtsdt  = '01MAR2024'D;
   trtedt  = '31MAR2024'D;
 RUN;
 * Check unique subject keys and treatment dates.;
 %adam_check(
      data = work.ex_check
    , kind = ADSL
    , out  = ex_checked
 )
|
|-------------------------------------------------------------------------------
| Change Log :
| Date        Programmer   Description
|-------------------------------------------------------------------------------
| 13-DEC-2026 Sapling      1.11.0: initial version.
|
*******************************************************************************/
%MACRO adam_check(
     data    =             /* The analysis data set to check */
   , kind    =             /* ADSL, BDS, BDSC or ADAE */
   , changes = no          /* yes: check numeric BASE, ABLFL, CHG and PCHG */
   , visitqc = no          /* yes: check visit assignment and ANL01FL */
   , out     =             /* A separate output data set */
   , debug   = no          /* yes: keep the work data sets _adam_check_* */
) / DES = 'Check keys, traceability, dates and derivation consistency';
  %LOCAL t0 k c v ch num key keys i left right;
  %LET t0 = %_spl_begin(adam_check);

  /* Step 1: the parameters and input columns */
  %IF not %_spl_need(adam_check, data kind out) %THEN %RETURN;
  %IF not %_spl_oneof(adam_check, debug, yes no) %THEN %RETURN;
  %IF not %_spl_adwork(adam_check, &out.) %THEN %RETURN;
  %IF not %_spl_oneof(adam_check, kind, adsl bds bdsc adae) %THEN %RETURN;
  %IF not %_spl_oneof(adam_check, changes, yes no) %THEN %RETURN;
  %IF not %_spl_oneof(adam_check, visitqc, yes no) %THEN %RETURN;

  /* Step 2: scope the checks to the requested profile */
  %LET k   = %UPCASE(&kind.);
  %LET v   = %UPCASE(&visitqc.);
  %LET c   = %UPCASE(&changes.);
  %LET ch  = studyid usubjid;
  %LET num = trtsdt trtedt;
  %LET key = usubjid;
  %IF (&c. = YES AND &k. ne BDS) OR (&v. = YES AND &k. ne BDS AND &k. ne BDSC) %THEN %DO;
    %PUT %STR(ERR)OR: [adam_check] incompatible options for kind=&k.;
    %PUT %STR(ERR)OR: [adam_check]   fix: use visitqc= for findings and changes= for numeric BDS.;
    %RETURN;
  %END;
  %IF &k. = ADSL %THEN %DO;
    %LET ch  = &ch. subjid siteid sex race ageu arm trt01p trt01a;
    %LET num = &num. age;
  %END;
  %ELSE %DO;
    %LET key = aseq;
    %LET ch  = &ch. trtp trta;
    %LET num = &num. aseq;
    %IF &k. = ADAE %THEN %LET num = &num. aeseq astdt aendt astdy aendy;
    %ELSE %DO;
      %LET ch  = &ch. paramcd param srcdom srcvar;
      %LET num = &num. adt ady srcseq;
      %IF &k. = BDS %THEN %LET num = &num. aval;
      %ELSE %LET ch = &ch. avalc;
      %IF &c. = YES %THEN %DO;
        %LET ch  = &ch. ablfl;
        %LET num = &num. base chg pchg;
      %END;
      %IF &v. = YES %THEN %DO;
        %LET ch  = &ch. avisit anl01fl;
        %LET num = &num. avisitn awlo awhi awtarget awtdiff;
      %END;
    %END;
  %END;
  %IF not %_spl_adam(adam_check, &data., _char=&ch., _num=&num.,
    _new=qcstatus qcissue qcrow, _out=&out.) %THEN %RETURN;

  /* Step 3: check keys and dates without losing the source row number */
  DATA _adam_check_rows;
    LENGTH qcissue $400;
    SET &data.;
    qcrow   = _N_;
    qcissue = '';
    IF CMISS(studyid, usubjid, &key.) THEN qcissue = 'MISSING_KEY';
    IF NMISS(trtsdt, trtedt) = 1 THEN qcissue = CATX('|', qcissue, 'EXPOSURE_PARTIAL');
    IF NMISS(trtsdt, trtedt) = 0 AND trtedt < trtsdt THEN
      qcissue = CATX('|', qcissue, 'EXPOSURE_ORDER');
    %IF &k. = ADSL %THEN %DO;
      IF CMISS(subjid, siteid) THEN qcissue = CATX('|', qcissue, 'SUBJECT_ID');
    %END;
    %ELSE %IF &k. = ADAE %THEN %DO;
      IF MISSING(aeseq) THEN qcissue = CATX('|', qcissue, 'SOURCE');
      IF NMISS(astdt, aendt) = 0 AND aendt < astdt THEN
        qcissue = CATX('|', qcissue, 'EVENT_ORDER');
      IF NMISS(astdt, trtsdt) = 0 THEN DO;
        IF astdy NE astdt - trtsdt + IFN(astdt >= trtsdt, 1, 0) THEN
          qcissue = CATX('|', qcissue, 'ASTDY');
      END;
      ELSE IF NOT MISSING(astdy) THEN qcissue = CATX('|', qcissue, 'ASTDY');
      IF NMISS(aendt, trtsdt) = 0 THEN DO;
        IF aendy NE aendt - trtsdt + IFN(aendt >= trtsdt, 1, 0) THEN
          qcissue = CATX('|', qcissue, 'AENDY');
      END;
      ELSE IF NOT MISSING(aendy) THEN qcissue = CATX('|', qcissue, 'AENDY');
    %END;
    %ELSE %DO;
      IF NOT PRXMATCH('/^[A-Z_][A-Z0-9_]{0,7}$/', STRIP(paramcd)) OR MISSING(param) THEN
        qcissue = CATX('|', qcissue, 'PARAMETER');
      IF CMISS(srcdom, srcvar, srcseq) THEN qcissue = CATX('|', qcissue, 'SOURCE');
      IF NMISS(adt, trtsdt) = 0 THEN DO;
        IF ady NE adt - trtsdt + IFN(adt >= trtsdt, 1, 0) THEN
          qcissue = CATX('|', qcissue, 'ADY');
      END;
      ELSE IF NOT MISSING(ady) THEN qcissue = CATX('|', qcissue, 'ADY');
    %END;
  RUN;
  %IF &syserr. > 4 %THEN %GOTO finish;
  %IF &k. = ADSL %THEN %LET keys = studyid usubjid;
  %ELSE %LET keys = studyid usubjid aseq;
  PROC SORT DATA=_adam_check_rows; BY &keys.; RUN;
  DATA _adam_check_eval;
    SET _adam_check_rows;
    BY &keys.;
    IF NOT (first.&key. AND last.&key.) THEN qcissue = CATX('|', qcissue, 'DUPLICATE_KEY');
  RUN;

  /* The observed profile uses one source record per subject and sequence. */
  %IF &k. ne ADSL %THEN %DO;
    %IF &k. = ADAE %THEN %DO;
      %LET keys = studyid usubjid aeseq;
      %LET key  = aeseq;
    %END;
    %ELSE %DO;
      %LET keys = studyid usubjid srcdom srcseq;
      %LET key  = srcseq;
    %END;
    PROC SORT DATA=_adam_check_eval; BY &keys.; RUN;
    DATA _adam_check_eval;
      SET _adam_check_eval;
      BY &keys.;
      IF NOT (first.&key. AND last.&key.) THEN qcissue = CATX('|', qcissue, 'REUSED_SOURCE');
    RUN;
  %END;

  /* Step 4: a parameter has exactly one code and a code has exactly one parameter */
  %IF &k. = BDS OR &k. = BDSC %THEN %DO;
    %DO i = 1 %TO 2;
      %LET left  = %SCAN(param paramcd, &i.);
      %LET right = %SCAN(paramcd param, &i.);
      PROC SORT DATA=_adam_check_eval; BY &left. &right.; RUN;
      DATA _adam_check_eval;
        SET _adam_check_eval;
        BY &left. &right.;
        IF first.&right. AND NOT first.&left. THEN qcissue = CATX('|', qcissue, 'PARAM_MAP');
      RUN;
    %END;
  %END;

  /* Step 5: compare BASE to the flagged value, including groups with no baseline */
  %IF &c. = YES %THEN %DO;
    PROC SORT DATA=_adam_check_eval; BY studyid usubjid paramcd; RUN;
    DATA _adam_check_bl;
      SET _adam_check_eval;
      BY studyid usubjid paramcd;
      RETAIN _sa_base _sa_n;
      IF FIRST.paramcd THEN DO;
        _sa_n    = 0;
        _sa_base = .;
      END;
      IF ablfl = 'Y' THEN DO;
        _sa_n + 1;
        _sa_base = aval;
      END;
      IF LAST.paramcd;
      KEEP studyid usubjid paramcd _sa_base _sa_n;
    RUN;
    DATA _adam_check_eval;
      MERGE _adam_check_eval _adam_check_bl;
      BY studyid usubjid paramcd;
      IF _sa_n > 1 OR ablfl NOT IN ('Y', '') OR (_sa_n AND MISSING(_sa_base))
         OR base NE _sa_base THEN qcissue = CATX('|', qcissue, 'BASELINE');
      IF NOT MISSING(chg) THEN DO;
             IF NMISS(base, aval) OR ablfl = 'Y' THEN qcissue = CATX('|', qcissue, 'CHG');
        ELSE IF ABS(chg - (aval - base)) > 1E-10 THEN qcissue = CATX('|', qcissue, 'CHG');
      END;
      IF NMISS(chg, base) OR base = 0 THEN DO;
        IF NOT MISSING(pchg) THEN qcissue = CATX('|', qcissue, 'PCHG');
      END;
      ELSE IF MISSING(pchg) OR ABS(pchg - 100 * (chg / base)) > 1E-10 THEN
        qcissue = CATX('|', qcissue, 'PCHG');
    RUN;
  %END;

  /* Step 6: one selected record per visit at most, with consistent window arithmetic */
  %IF &v. = YES %THEN %DO;
    PROC SORT DATA=_adam_check_eval; BY studyid usubjid paramcd avisitn; RUN;
    DATA _adam_check_eval;
      SET _adam_check_eval;
      BY studyid usubjid paramcd avisitn;
      IF FIRST.avisitn THEN _sa_seen = 0;
      IF anl01fl = 'Y' THEN _sa_seen + 1;
      IF _sa_seen > 1 OR anl01fl NOT IN ('Y', '') THEN qcissue = CATX('|', qcissue, 'FLAG');
      %IF &k. = BDS %THEN %DO;
        IF anl01fl = 'Y' AND MISSING(aval) THEN qcissue = CATX('|', qcissue, 'SELECTED_MISSING');
      %END;
      %ELSE %DO;
        IF anl01fl = 'Y' AND MISSING(avalc) THEN qcissue = CATX('|', qcissue, 'SELECTED_MISSING');
      %END;
      IF MISSING(avisitn) THEN DO;
        IF NOT MISSING(anl01fl) OR NOT MISSING(avisit) OR NMISS(awlo, awhi, awtarget, awtdiff) < 4
          THEN qcissue = CATX('|', qcissue, 'WINDOW');
      END;
      ELSE IF CMISS(avisit, ady, awlo, awhi, awtarget, awtdiff) OR ady < awlo OR ady > awhi
         OR awtarget < awlo OR awtarget > awhi OR awtarget = 0 OR ady = 0 THEN
        qcissue = CATX('|', qcissue, 'WINDOW');
      ELSE IF awtdiff NE ABS(ady - awtarget) - IFN(SIGN(ady) NE SIGN(awtarget), 1, 0) THEN
        qcissue = CATX('|', qcissue, 'DISTANCE');
    RUN;
  %END;

  /* Step 7: one verdict per source row and a failure on empty input */
  PROC SORT DATA=_adam_check_eval; BY qcrow; RUN;
  DATA &out.;
    LENGTH qcstatus $4 qcissue $400;
    IF _N_ = 1 AND _sa_count = 0 THEN DO;
      qcstatus = 'FAIL';
      qcissue  = 'EMPTY_INPUT';
      OUTPUT;
      STOP;
    END;
    SET _adam_check_eval NOBS=_sa_count;
    qcstatus = IFC(MISSING(qcissue), 'PASS', 'FAIL');
    OUTPUT;
    KEEP studyid usubjid qcrow qcstatus qcissue;
  RUN;

  /* Step 8: keep intermediate data only on request */
  %finish:
  %IF %UPCASE(&debug.) ne YES %THEN %DO;
    PROC DATASETS LIBRARY=work NOLIST NOWARN;
      DELETE _adam_check_:;
    QUIT;
  %END;
  %_spl_end(adam_check, &t0., &debug.)
%MEND adam_check;
