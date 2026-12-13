/*******************************************************************************
| Macro Name    : adam_change.sas
| SAS Version   : SAS 9.4
| Macro Version : 1.11.0
| Created By    : Sapling
| Date          : 13DEC2026
| License       : Commercial, DataStep Labs (see LICENSE)
|
| Macro Purpose : Selects the latest eligible nonmissing baseline per group. A
|                 tie uses the highest sequence. The caller defines baseline
|                 and change eligibility separately. Carries the observed
|                 baseline to every record and derives change on eligible
|                 nonbaseline rows. Does not divide by zero.
| Procedure     : PROC SORT, DATA step, MERGE
| Proven        : Synthetic cases with expected results, ran on SAS 9.4 M9,
|                 13DEC2026
|
| Input Parameters :
|
| Name        Description                                         Default
|-------------------------------------------------------------------------------
| data        Observed numeric BDS data with AVAL                 Required
| where       Condition identifying eligible baseline records     Required
| by          Grouping keys, including any period and baseline    studyid usubjid paramcd
|             type
| date        Numeric order variable such as adt or adtm          adt
| seq         Numeric sequence breaking ties on the same date     aseq
| post        Condition specifying the rows for change            Required
| out         A separate output data set                          Required
| debug       yes: keep the work data sets _adam_change_*         no
|-------------------------------------------------------------------------------
|
| Output        : OUT: a data set in the original order with ABLFL, BASE, CHG
|                 and PCHG. Without a baseline these variables remain missing.
|                 Group by BASETYPE as well when the study has multiple
|                 baseline definitions.
|
| Example:
|
 DATA ex_measures;
   studyid = 'DEMO';
   usubjid = '01';
   paramcd = 'SBP';
   DO aseq = 1 TO 3;
     ady  = CHOOSEN(aseq, -1, 7, 9);
     adt  = CHOOSEN(aseq, '29FEB2024'D, '07MAR2024'D, '09MAR2024'D);
     aval = CHOOSEN(aseq, 120, 132, 117);
     OUTPUT;
   END;
 RUN;
 * Use the last pre-treatment result for post-treatment changes.;
 %adam_change(
      data  = work.ex_measures
    , where = (NOT MISSING(ady) AND ady < 0)
    , post  = (ady > 0)
    , out   = ex_change
 )
|
|-------------------------------------------------------------------------------
| Change Log :
| Date        Programmer   Description
|-------------------------------------------------------------------------------
| 13-DEC-2026 Sapling      1.11.0: initial version.
|
*******************************************************************************/
%MACRO adam_change(
     data  =             /* Observed numeric BDS data with AVAL */
   , where =             /* Condition identifying eligible baseline records */
   , by    = studyid usubjid paramcd/* The baseline groups */
   , date  = adt         /* Numeric order variable such as adt or adtm */
   , seq   = aseq        /* Numeric sequence breaking ties on the same date */
   , post  =             /* Condition specifying the rows for change */
   , out   =             /* A separate output data set */
   , debug = no          /* yes: keep the work data sets _adam_change_* */
) / DES = 'Select a baseline and derive changes within each group';
  %LOCAL t0 invalid last;
  %LET t0 = %_spl_begin(adam_change);

  /* Step 1: the parameters and input columns */
  %IF not %_spl_need(adam_change, data where post out) %THEN %RETURN;
  %IF not %_spl_oneof(adam_change, debug, yes no) %THEN %RETURN;
  %IF not %_spl_adwork(adam_change, &out.) %THEN %RETURN;
  %IF not %_spl_need(adam_change, by date seq) %THEN %RETURN;
  %IF not %_spl_adam(adam_change, &data., _vars=&by., _num=aval &date. &seq.,
    _new=ablfl base chg pchg, _out=&out.) %THEN %RETURN;

  /* Step 2: validate both expressions against the source columns before any assignments */
  %LET invalid = 0;
  %LET last    = %SCAN(&by., -1, %STR( ));
  DATA _NULL_;
    SET &data.(OBS=0);
    WHERE (&where.) OR (&post.);
  RUN;
  %IF &syserr. > 4 %THEN %RETURN;
  DATA _adam_change_rows;
    SET &data.;
    _sa_row  = _N_;
    _sa_base = 0;
    _sa_post = 0;
    IF (&where.) AND NMISS(aval, &date.) = 0 THEN _sa_base = 1;
    IF (&post.) AND NMISS(aval, &date.) = 0 THEN _sa_post = 1;
    IF CMISS(OF &by. &seq.) THEN CALL SYMPUTX('invalid', 1, 'L');
  RUN;
  PROC SORT DATA=_adam_change_rows; BY &by. &date. &seq.; RUN;

  /* Step 3: identify a single source record for the baseline value */
  DATA _adam_change_bl;
    SET _adam_change_rows;
    BY &by. &date. &seq.;
    RETAIN base _sa_selected;
    IF first.&last. THEN CALL MISSING(base, _sa_selected);
    IF NOT first.&seq. THEN CALL SYMPUTX('invalid', 1, 'L');
    IF _sa_base THEN DO;
      base         = aval;
      _sa_selected = _sa_row;
    END;
    IF last.&last.;
    KEEP &by. base _sa_selected;
  RUN;
  %IF &invalid. OR &syserr. > 4 %THEN %DO;
    %PUT %STR(ERR)OR: [adam_change] missing group or ambiguous order in data=;
    %PUT %STR(ERR)OR: [adam_change]   fix: give by= complete keys and seq= a unique tie breaker.;
    %GOTO finish;
  %END;

  /* Step 4: attach the baseline to the same group and restore input order */
  DATA _adam_change_join;
    LENGTH ablfl $1;
    MERGE _adam_change_rows _adam_change_bl;
    BY &by.;
    IF _sa_row = _sa_selected THEN ablfl = 'Y';
    ELSE IF _sa_post AND NOT MISSING(base) THEN DO;
      chg = aval - base;
      IF base NE 0 THEN pchg = 100 * (chg / base);
    END;
    LABEL ablfl = 'Baseline Record Flag' base = 'Baseline Value'
          chg   = 'Change from Baseline' pchg = 'Percent Change from Baseline';
  RUN;
  PROC SORT DATA=_adam_change_join OUT=&out.(DROP=_sa_:); BY _sa_row; RUN;

  /* Step 5: keep intermediate data only on request */
  %finish:
  %IF %UPCASE(&debug.) ne YES %THEN %DO;
    PROC DATASETS LIBRARY=work NOLIST NOWARN;
      DELETE _adam_change_:;
    QUIT;
  %END;
  %_spl_end(adam_change, &t0., &debug.)
%MEND adam_change;
