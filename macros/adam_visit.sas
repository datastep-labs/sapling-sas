/*******************************************************************************
| Macro Name    : adam_visit.sas
| SAS Version   : SAS 9.4
| Macro Version : 1.11.0
| Created By    : Sapling
| Date          : 13DEC2026
| License       : Commercial, DataStep Labs (see LICENSE)
|
| Macro Purpose : Maps analysis days to disjoint inclusive windows supplied by
|                 the caller. Marks one eligible record closest to target per
|                 group and window. The caller chooses earlier or later for
|                 equidistant days. Within one day the smaller sequence wins.
|                 Days -1 and 1 are one day apart. Retains every input record.
| Procedure     : PROC SORT, DATA step, MERGE
| Proven        : Synthetic cases with expected results, ran on SAS 9.4 M9,
|                 13DEC2026
|
| Input Parameters :
|
| Name        Description                                         Default
|-------------------------------------------------------------------------------
| data        BDS records with ADY                                Required
| from        Windows with AVISIT, AVISITN, AWLO, AWHI and        Required
|             AWTARGET
| where       Condition identifying eligible analysis records     Required
| by          Group columns, including any analysis strata        studyid usubjid paramcd
| seq         Numeric sequence used to break same day ties        aseq
| tie         earlier or later for equidistant days               Required
| out         A separate output data set                          Required
| debug       yes: keep the work data sets _adam_visit_*          no
|-------------------------------------------------------------------------------
|
| Output        : OUT: a data set in source order with AVISIT, AVISITN,
|                 AWRANGE, AWLO, AWHI, AWTARGET, AWTDIFF, AWU and ANL01FL. Out
|                 of window days have no assigned visit.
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
 DATA ex_windows;
   avisit   = 'Week 1';
   avisitn  = 1;
   awlo     = 6;
   awhi     = 10;
   awtarget = 8;
 RUN;
 * Resolve a tie between Days 7 and 9 in favour of Day 9.;
 %adam_visit(
      data  = work.ex_measures
    , from  = work.ex_windows
    , where = (NOT MISSING(aval))
    , tie   = later
    , out   = ex_visits
 )
|
|-------------------------------------------------------------------------------
| Change Log :
| Date        Programmer   Description
|-------------------------------------------------------------------------------
| 13-DEC-2026 Sapling      1.11.0: initial version.
|
*******************************************************************************/
%MACRO adam_visit(
     data  =             /* BDS records with ADY */
   , from  =             /* One row per window */
   , where =             /* Condition identifying eligible analysis records */
   , by    = studyid usubjid paramcd/* The analysis groups */
   , seq   = aseq        /* Numeric sequence used to break same day ties */
   , tie   =             /* earlier or later for equidistant days */
   , out   =             /* A separate output data set */
   , debug = no          /* yes: keep the work data sets _adam_visit_* */
) / DES = 'Assign analysis windows and select one record per visit';
  %LOCAL t0 invalid order i field;
  %LET t0 = %_spl_begin(adam_visit);

  /* Step 1: the parameters and input columns */
  %IF not %_spl_need(adam_visit, data from where tie out) %THEN %RETURN;
  %IF not %_spl_oneof(adam_visit, debug, yes no) %THEN %RETURN;
  %IF not %_spl_adwork(adam_visit, &out.) %THEN %RETURN;
  %IF not %_spl_oneof(adam_visit, tie, earlier later) %THEN %RETURN;
  %IF not %_spl_need(adam_visit, by seq) %THEN %RETURN;
  %IF not %_spl_adam(adam_visit, &from., _char=avisit, _out=&out.,
    _num=avisitn awlo awhi awtarget) %THEN %RETURN;
  %IF not %_spl_adam(adam_visit, &data., _vars=&by., _num=ady &seq., _out=&out.,
    _new=avisit avisitn awrange awlo awhi awtarget awtdiff awu anl01fl) %THEN %RETURN;

  /* Step 2: every visit has one name, one number and one unambiguous range */
  %LET invalid = 0;
  %LET order   = ady;
  %IF %UPCASE(&tie.) = LATER %THEN %LET order = DESCENDING ady;
  PROC SORT DATA=&from.(KEEP=avisit avisitn awlo awhi awtarget) OUT=_adam_visit_plan; BY awlo; RUN;
  %IF %_spl_nobs(_adam_visit_plan) = 0 %THEN %LET invalid = 1;
  DATA _NULL_;
    SET _adam_visit_plan;
    RETAIN _sa_hi;
    IF CMISS(avisit, avisitn, awlo, awhi, awtarget) OR awlo <= _sa_hi
       OR awlo > awtarget OR awtarget > awhi OR awlo = 0 OR awhi = 0 OR awtarget = 0
       OR INT(awlo) NE awlo OR INT(awhi) NE awhi OR INT(awtarget) NE awtarget
       OR LENGTHN(avisit) > 200 THEN CALL SYMPUTX('invalid', 1, 'L');
    _sa_hi = awhi;
  RUN;
  %DO i = 1 %TO 2;
    %LET field = %SCAN(avisit avisitn, &i.);
    PROC SORT DATA=_adam_visit_plan OUT=_adam_visit_id; BY &field.; RUN;
    DATA _NULL_;
      SET _adam_visit_id;
      BY &field.;
      IF NOT first.&field. THEN CALL SYMPUTX('invalid', 1, 'L');
    RUN;
  %END;
  %IF &invalid. OR &syserr. > 4 %THEN %DO;
    %PUT %STR(ERR)OR: [adam_visit] invalid or overlapping windows in from=;
    %PUT %STR(ERR)OR: [adam_visit]   fix: give unique visits with a target inside each range.;
    %GOTO finish;
  %END;

  /* Step 3: use the actual distance in days without a day zero */
  DATA _NULL_;
    SET &data.(OBS=0);
    WHERE &where.;
  RUN;
  %IF &syserr. > 4 %THEN %GOTO finish;
  DATA _adam_visit_rows;
    LENGTH awrange $64 awu $8;
    SET &data.;
    _sa_row  = _N_;
    _sa_skip = 1;
    IF CMISS(OF &by. &seq.) OR ady = 0 THEN CALL SYMPUTX('invalid', 1, 'L');
    IF NOT MISSING(ady) THEN DO;
      IF INT(ady) NE ady THEN CALL SYMPUTX('invalid', 1, 'L');
    END;
    DO _sa_j = 1 TO _sa_n;
      SET _adam_visit_plan POINT=_sa_j NOBS=_sa_n;
      IF NOT MISSING(ady) AND awlo <= ady AND ady <= awhi THEN LEAVE;
    END;
    IF _sa_j > _sa_n THEN CALL MISSING(avisit, avisitn, awlo, awhi, awtarget);
    ELSE DO;
      awtdiff = ABS(ady - awtarget);
      IF SIGN(ady) NE SIGN(awtarget) THEN awtdiff = awtdiff - 1;
      awu     = 'DAYS';
      awrange = CATX(' ', awlo, 'to', awhi, 'DAYS');
      IF &where. THEN _sa_skip = 0;
    END;
    LABEL avisit   = 'Analysis Visit'
          avisitn  = 'Analysis Visit (N)'
          awlo     = 'Analysis Window Beginning Timepoint'
          awhi     = 'Analysis Window Ending Timepoint'
          awtarget = 'Analysis Window Target'
          awtdiff  = 'Analysis Window Diff from Target'
          awrange  = 'Analysis Window Valid Relative Range'
          awu      = 'Analysis Window Unit';
  RUN;
  %IF &syserr. > 4 %THEN %GOTO finish;

  /* Step 4: one eligible record at most, with an explicit order for ties */
  PROC SORT DATA=_adam_visit_rows; BY &by. avisitn _sa_skip awtdiff &order. &seq.; RUN;
  DATA _adam_visit_choice;
    LENGTH anl01fl $1;
    SET _adam_visit_rows;
    BY &by. avisitn _sa_skip awtdiff &order. &seq.;
    IF NOT first.&seq. THEN CALL SYMPUTX('invalid', 1, 'L');
    IF FIRST.avisitn AND NOT _sa_skip THEN anl01fl = 'Y';
    LABEL anl01fl = 'Analysis Flag 01';
  RUN;
  %IF &invalid. OR &syserr. > 4 %THEN %DO;
    %PUT %STR(ERR)OR: [adam_visit] bad key or invalid day in data=;
    %PUT %STR(ERR)OR: [adam_visit]   fix: check by= and seq= and exclude day zero.;
    %GOTO finish;
  %END;
  PROC SORT DATA=_adam_visit_choice OUT=&out.(DROP=_sa_:); BY _sa_row; RUN;

  /* Step 5: keep intermediate data only on request */
  %finish:
  %IF %UPCASE(&debug.) ne YES %THEN %DO;
    PROC DATASETS LIBRARY=work NOLIST NOWARN;
      DELETE _adam_visit_:;
    QUIT;
  %END;
  %_spl_end(adam_visit, &t0., &debug.)
%MEND adam_visit;
