/*******************************************************************************
| Macro Name    : adam_adsl.sas
| SAS Version   : SAS 9.4
| Macro Version : 1.11.0
| Created By    : Sapling
| Date          : 13DEC2026
| License       : Commercial, DataStep Labs (see LICENSE)
|
| Macro Purpose : Builds a single period subject data set from DM and
|                 qualifying EX records. Keeps every DM subject and separate
|                 planned and actual treatments. The caller specifies which EX
|                 records count, including the rule for placebo. Optional SAFFL
|                 uses that same rule. Exposure dates must be complete.
| Procedure     : PROC SORT, DATA step, MERGE
| Proven        : Synthetic cases with expected results, ran on SAS 9.4 M9,
|                 13DEC2026
|
| Input Parameters :
|
| Name        Description                                         Default
|-------------------------------------------------------------------------------
| data        DM with the required ADSL demographic variables     Required
| from        EX with EXSEQ, EXSTDTC and EXENDTC                  Required
| where       Condition selecting qualifying EX records,          Required
|             including any placebo rule
| planned     Character source of planned treatment in DM         arm
| actual      Character source of actual treatment in DM          actarm
| endrule     require: a complete end date or start: use the      require
|             start when the end is absent
| safety      none or exposed to derive SAFFL from qualifying EX  none
| out         A separate output data set                          Required
| debug       yes: keep the work data sets _adam_adsl_*           no
|-------------------------------------------------------------------------------
|
| Output        : OUT: one row per DM subject, TRT01P, TRT01A, TRTSDT, TRTEDT,
|                 FEXSEQ and LEXSEQ for source tracing, and optionally SAFFL.
|                 With endrule=start, TRTEDTF is Y if the selected end date
|                 was wholly imputed. Unexposed subjects retain missing dates.
|
| Example:
|
 DATA ex_dm;
   studyid = 'DEMO';
   siteid  = '01';
   age     = 61;
   ageu    = 'YEARS';
   sex     = 'F';
   race    = 'ASIAN';
   arm     = 'Active';
   actarm  = arm;
   usubjid = 'DEMO-01';
   subjid  = '01';
   OUTPUT;
   usubjid = 'DEMO-02';
   subjid  = '02';
   OUTPUT;
 RUN;
 DATA ex_dose;
   studyid = 'DEMO';
   usubjid = 'DEMO-01';
   exseq   = 1;
   exdose  = 2;
   exstdtc = '2024-03-01';
   exendtc = '2024-03-14';
 RUN;
 * Keep both subjects and flag only the exposed subject.;
 %adam_adsl(
      data   = work.ex_dm
    , from   = work.ex_dose
    , where  = (exdose > 0)
    , safety = exposed
    , out    = ex_subjects
 )
|
|-------------------------------------------------------------------------------
| Change Log :
| Date        Programmer   Description
|-------------------------------------------------------------------------------
| 13-DEC-2026 Sapling      1.11.0: initial version.
|
*******************************************************************************/
%MACRO adam_adsl(
     data    =             /* DM with the required ADSL demographic variables */
   , from    =             /* EX with EXSEQ, EXSTDTC and EXENDTC */
   , where   =             /* Condition for a qualifying dose */
   , planned = arm         /* Character source of planned treatment in DM */
   , actual  = actarm      /* Character source of actual treatment in DM */
   , endrule = require     /* require or start for an absent EXENDTC */
   , safety  = none        /* none or exposed for SAFFL */
   , out     =             /* A separate output data set */
   , debug   = no          /* yes: keep the work data sets _adam_adsl_* */
) / DES = 'Derive single period subjects from DM and EX';
  %LOCAL t0 invalid add;
  %LET t0 = %_spl_begin(adam_adsl);

  /* Step 1: the parameters and input columns */
  %IF not %_spl_need(adam_adsl, data from where out) %THEN %RETURN;
  %IF not %_spl_oneof(adam_adsl, debug, yes no) %THEN %RETURN;
  %IF not %_spl_adwork(adam_adsl, &out.) %THEN %RETURN;
  %IF not %_spl_oneof(adam_adsl, endrule, require start) %THEN %RETURN;
  %IF not %_spl_oneof(adam_adsl, safety, none exposed) %THEN %RETURN;
  %IF not %_spl_need(adam_adsl, planned actual) %THEN %RETURN;
  %IF not %_spl_adam(adam_adsl, &from., _char=studyid usubjid exstdtc exendtc,
    _num=exseq, _new=trtsdt trtedt fexseq lexseq trtedtf, _out=&out.) %THEN %RETURN;

  %LET invalid = 0;  /* any broken source key or exposure date */
  %LET add     = trt01p trt01a trtsdt trtedt fexseq lexseq;  /* new columns */
  %IF %UPCASE(&endrule.) = START %THEN %LET add = &add. trtedtf;  /* imputation */
  %IF %UPCASE(&safety.) = EXPOSED %THEN %LET add = &add. saffl;  /* safety flag */
  %IF not %_spl_adam(adam_adsl, &data., _num=age, _out=&out., _new=&add.,
    _char=studyid usubjid subjid siteid ageu sex race arm &planned. &actual.) %THEN %RETURN;

  /* Step 2: check the key of each contributing record and the selected dose interval */
  PROC SORT DATA=&data. OUT=_adam_adsl_dm; BY studyid usubjid; RUN;
  %IF &syserr. > 4 %THEN %GOTO finish;
  PROC SORT DATA=&from. OUT=_adam_adsl_ex;
    WHERE &where.;
    BY studyid usubjid exseq;
  RUN;
  %IF &syserr. > 4 %THEN %GOTO finish;
  DATA _adam_adsl_dates;
    SET _adam_adsl_ex;
    BY studyid usubjid exseq;
    %IF %UPCASE(&endrule.) = START %THEN %DO;
      LENGTH trtedtf $1;
      RETAIN trtedtf;
      LABEL trtedtf = 'Date of Last Exposure Imput. Flag';
      IF FIRST.usubjid THEN CALL MISSING(trtedtf);
      KEEP trtedtf;
    %END;
    RETAIN trtsdt trtedt fexseq lexseq;  /* new columns */
    IF FIRST.usubjid THEN CALL MISSING(trtsdt, trtedt, fexseq, lexseq);
    _sa_invalid = 0;
    %_spl_isodate(exstdtc, _sa_start, _sa_sf, _rule=none)
    %_spl_isodate(exendtc, _sa_end, _sa_ef, _rule=none)
    %IF %UPCASE(&endrule.) = START %THEN %DO;
      IF MISSING(exendtc) THEN _sa_end = _sa_start;
    %END;
    IF _sa_invalid OR CMISS(studyid, usubjid, exseq, _sa_start, _sa_end)
        OR NOT FIRST.exseq OR _sa_end < _sa_start THEN CALL SYMPUTX('invalid', 1, 'L');
    IF MISSING(trtsdt) OR _sa_start < trtsdt THEN DO;
      trtsdt = _sa_start;
      fexseq = exseq;
    END;
    IF MISSING(trtedt) OR _sa_end >= trtedt THEN DO;
      trtedt = _sa_end;
      lexseq = exseq;
      %IF %UPCASE(&endrule.) = START %THEN %DO;
        trtedtf = IFC(MISSING(exendtc), 'Y', '');
      %END;
    END;
    IF LAST.usubjid;
    KEEP studyid usubjid trtsdt trtedt fexseq lexseq;  /* new columns */
  RUN;
  %IF &syserr. > 4 OR &invalid. %THEN %DO;
    %PUT %STR(ERR)OR: [adam_adsl] invalid dose dates or duplicate or missing key in from=;
    %PUT %STR(ERR)OR: [adam_adsl]   fix: check EXSEQ and complete ordered exposure dates.;
    %GOTO finish;
  %END;

  /* Step 3: a subject can lack exposure but every selected exposure needs a DM record */
  DATA _adam_adsl_join;
    LENGTH trt01p trt01a $200;
    %_spl_adkey(_adam_adsl_dm, _adam_adsl_dates)
    MERGE _adam_adsl_dm(IN=_sa_dm) _adam_adsl_dates(IN=_sa_ex);
    BY studyid usubjid;
    IF NOT _sa_dm OR NOT FIRST.usubjid OR CMISS(studyid, usubjid) OR
       MAX(LENGTHN(&planned.), LENGTHN(&actual.)) > 200 THEN CALL SYMPUTX('invalid', 1, 'L');
    trt01p = &planned.;
    trt01a = &actual.;
    FORMAT trtsdt trtedt DATE9.;
    LABEL trt01p = 'Planned Treatment for Period 01'
          trt01a = 'Actual Treatment for Period 01'
          trtsdt = 'Date of First Exposure to Treatment'
          trtedt = 'Date of Last Exposure to Treatment'
          fexseq = 'EX Sequence for First Exposure'
          lexseq = 'EX Sequence for Last Exposure';
    %IF %UPCASE(&safety.) = EXPOSED %THEN %DO;
      LENGTH saffl $1;
      LABEL saffl = 'Safety Population Flag';
      saffl = IFC(_sa_ex, 'Y', 'N');
    %END;
  RUN;
  %IF &syserr. > 4 OR &invalid. %THEN %DO;
    %PUT %STR(ERR)OR: [adam_adsl] invalid data= key or treatment length;
    %PUT %STR(ERR)OR: [adam_adsl]   fix: give one DM per subject, treatments up to 200 bytes.;
    %GOTO finish;
  %END;

  /* Step 4: keep the original DM columns */
  DATA &out.(LABEL='Subject-Level Analysis Dataset');
    SET _adam_adsl_join;
  RUN;

  /* Step 5: keep intermediate data only on request */
  %finish:
  %IF %UPCASE(&debug.) ne YES %THEN %DO;
    PROC DATASETS LIBRARY=work NOLIST NOWARN;
      DELETE _adam_adsl_:;
    QUIT;
  %END;
  %_spl_end(adam_adsl, &t0., &debug.)
%MEND adam_adsl;
