/*******************************************************************************
| Macro Name    : adam_bds.sas
| SAS Version   : SAS 9.4
| Macro Version : 1.11.0
| Created By    : Sapling
| Date          : 13DEC2026
| License       : Commercial, DataStep Labs (see LICENSE)
|
| Macro Purpose : Builds observed single period BDS records from an SDTM
|                 findings domain such as VS or LB. The mapping explicitly
|                 identifies each analysis parameter by test, standardized unit
|                 and optionally a qualifier. Accepts one standardized value
|                 type per call. Stops on duplicate source keys, ambiguous
|                 mappings or unmatched records.
| Procedure     : PROC SORT, DATA step, MERGE
| Proven        : Synthetic cases with expected results, ran on SAS 9.4 M9,
|                 13DEC2026
|
| Input Parameters :
|
| Name        Description                                         Default
|-------------------------------------------------------------------------------
| data        The input SDTM findings domain                      Required
| from        Single period ADSL with TRT01P, TRT01A, TRTSDT and  Required
|             TRTEDT
| where       Condition selecting the findings to map             Optional
| domain      Two letter domain prefix, for example VS or LB      Required
| map         Data set with character TESTCD, UNIT, PARAMCD,      Required
|             PARAM and optionally QUALVAL
| qual        Character qualifier such as vspos to match to       Optional
|             QUALVAL
| kind        Numeric for standard numeric results or character   numeric
|             for standard character results
| out         A separate output data set                          Required
| debug       yes: keep the work data sets _adam_bds_*            no
|-------------------------------------------------------------------------------
|
| Output        : OUT: a data set retaining the source, with ASEQ, PARAMCD,
|                 PARAM, AVAL or AVALC, ADT, ADY, TRTP, TRTA, TRTSDT, TRTEDT,
|                 SRCDOM, SRCVAR and SRCSEQ. A partial date leaves ADT and ADY
|                 missing.
|
| Example:
|
 DATA ex_sl;
   studyid = 'DEMO';
   usubjid = '01';
   trt01p  = 'Active';
   trt01a  = 'Active';
   trtsdt  = '01MAR2024'D;
   trtedt  = '31MAR2024'D;
 RUN;
 DATA ex_vs;
   studyid  = 'DEMO';
   usubjid  = '01';
   vsseq    = 3;
   vstestcd = 'SYSBP';
   vsstresn = 132;
   vsstresu = 'mmHg';
   vsdtc    = '2024-03-08';
 RUN;
 DATA ex_map;
   testcd  = 'SYSBP';
   unit    = 'mmHg';
   paramcd = 'SBP';
   param   = 'Systolic Blood Pressure (mmHg)';
 RUN;
 * Map an observed result to a parameter with units.;
 %adam_bds(
      data   = work.ex_vs
    , from   = work.ex_sl
    , domain = VS
    , map    = ex_map
    , out    = ex_bds
 )
|
|-------------------------------------------------------------------------------
| Change Log :
| Date        Programmer   Description
|-------------------------------------------------------------------------------
| 13-DEC-2026 Sapling      1.11.0: initial version.
|
*******************************************************************************/
%MACRO adam_bds(
     data   =             /* The input SDTM findings domain */
   , from   =             /* The single period ADSL data set */
   , where  =             /* Condition selecting the findings to map */
   , domain =             /* Two letter domain prefix, for example VS or LB */
   , map    =             /* Mapping from test and unit to a parameter */
   , qual   =             /* Optional character qualifier column */
   , kind   = numeric     /* numeric or character */
   , out    =             /* A separate output data set */
   , debug  = no          /* yes: keep the work data sets _adam_bds_* */
) / DES = 'Map SDTM findings to observed BDS rows';
  %LOCAL t0 invalid d ch num add mc;
  %LET t0 = %_spl_begin(adam_bds);

  /* Step 1: the parameters and input columns */
  %IF not %_spl_need(adam_bds, data from domain map out) %THEN %RETURN;
  %IF not %_spl_oneof(adam_bds, debug, yes no) %THEN %RETURN;
  %IF not %_spl_adwork(adam_bds, &out.) %THEN %RETURN;
  %IF not %_spl_oneof(adam_bds, kind, numeric character) %THEN %RETURN;
  %IF %LENGTH(&domain.) ne 2 OR %SYSFUNC(NOTALPHA(&domain.)) %THEN %DO;
    %PUT %STR(ERR)OR: [adam_bds] invalid domain=&domain.;
    %PUT %STR(ERR)OR: [adam_bds]   fix: give domain= a two letter prefix.;
    %RETURN;
  %END;

  %LET invalid = 0;  /* source or mapping failures */
  %LET d       = %UPCASE(&domain.);  /* the SDTM prefix */
  %LET ch      = studyid usubjid &d.testcd &d.stresu &d.dtc &qual.;  /* text inputs */
  %LET num     = &d.seq;  /* numeric inputs */
  %LET add     = aseq paramcd param aval avalc adt ady trtp trta trtsdt trtedt;  /* results */
  %LET mc      = testcd unit paramcd param;  /* required mapping columns */
  %IF %LENGTH(&qual.) %THEN %LET mc = &mc. qualval;  /* qualifier for a second key */
  %IF %UPCASE(&kind.) = NUMERIC %THEN %LET num = &num. &d.stresn;  /* numeric result */
  %ELSE %LET ch = &ch. &d.stresc;  /* character result */
  %IF not %_spl_adam(adam_bds, &data., _char=&ch., _num=&num., _out=&out.,
    _new=&add. srcdom srcvar srcseq) %THEN %RETURN;
  %IF not %_spl_adam(adam_bds, &from., _char=studyid usubjid trt01p trt01a,
    _num=trtsdt trtedt, _out=&out.) %THEN %RETURN;
  %IF not %_spl_adam(adam_bds, &map., _char=&mc., _out=&out.) %THEN %RETURN;

  /* Step 2: require one record per source key and a bijection of parameter names and codes */
  DATA _adam_bds_map;
    LENGTH _sa_test _sa_unit _sa_qual $200;
    SET &map.;
    IF CMISS(testcd, paramcd, param) OR LENGTHN(paramcd) > 8 OR LENGTHN(param) > 200
        OR NOT PRXMATCH('/^[A-Z_][A-Z0-9_]{0,7}$/', STRIP(paramcd))
        OR MAX(LENGTHN(testcd), LENGTHN(unit)) > 200 THEN CALL SYMPUTX('invalid', 1, 'L');
    _sa_test = testcd;
    _sa_unit = unit;
    _sa_qual = '';
    %IF %LENGTH(&qual.) %THEN %DO;
      IF LENGTHN(qualval) > 200 THEN CALL SYMPUTX('invalid', 1, 'L');
      _sa_qual = qualval;
    %END;
    KEEP _sa_test _sa_unit _sa_qual paramcd param;
  RUN;
  PROC SORT DATA=_adam_bds_map; BY paramcd param; RUN;
  DATA _NULL_;
    SET _adam_bds_map;
    BY paramcd param;
    IF FIRST.param AND NOT FIRST.paramcd THEN CALL SYMPUTX('invalid', 1, 'L');
  RUN;
  PROC SORT DATA=_adam_bds_map; BY param paramcd; RUN;
  DATA _NULL_;
    SET _adam_bds_map;
    BY param paramcd;
    IF FIRST.paramcd AND NOT FIRST.param THEN CALL SYMPUTX('invalid', 1, 'L');
  RUN;
  PROC SORT DATA=_adam_bds_map; BY _sa_test _sa_unit _sa_qual; RUN;
  DATA _NULL_;
    SET _adam_bds_map;
    BY _sa_test _sa_unit _sa_qual;
    IF NOT FIRST._sa_qual THEN CALL SYMPUTX('invalid', 1, 'L');
  RUN;
  %IF &invalid. OR &syserr. > 4 %THEN %DO;
    %PUT %STR(ERR)OR: [adam_bds] ambiguous or invalid map=&map.;
    %PUT %STR(ERR)OR: [adam_bds]   fix: give each key one valid PARAMCD and unique PARAM.;
    %GOTO finish;
  %END;

  /* Step 3: retain the source sequence and preserve the original date */
  DATA _adam_bds_find;
    LENGTH _sa_test _sa_unit _sa_qual $200 srcdom srcvar $8;
    SET &data.;
    %IF %LENGTH(%SUPERQ(where)) %THEN %DO;
      WHERE &where.;
    %END;
    _sa_invalid = 0;
    _sa_test    = &d.testcd;
    _sa_unit    = &d.stresu;
    _sa_qual    = '';
    IF MAX(LENGTHN(&d.testcd), LENGTHN(&d.stresu)) > 200 THEN _sa_invalid = 1;
    %IF %LENGTH(&qual.) %THEN %DO;
      IF LENGTHN(&qual.) > 200 THEN _sa_invalid = 1;
      _sa_qual = &qual.;
    %END;
    srcdom = "&d.";
    srcseq = &d.seq;
    %IF %UPCASE(&kind.) = NUMERIC %THEN %DO;
      srcvar = "&d.STRESN";
      aval   = &d.stresn;
      LABEL aval = 'Analysis Value';
    %END;
    %ELSE %DO;
      srcvar = "&d.STRESC";
      avalc  = &d.stresc;
      LABEL avalc = 'Analysis Value (C)';
    %END;
    %_spl_isodate(&d.dtc, adt, _sa_flag, _rule=none)
    IF _sa_invalid THEN CALL SYMPUTX('invalid', 1, 'L');
    FORMAT adt DATE9.;
    LABEL adt = 'Analysis Date' srcdom = 'Source Data' srcvar = 'Source Variable'
          srcseq = 'Source Sequence Number';
  RUN;
  %IF &syserr. > 4 %THEN %GOTO finish;

  /* Step 4: attach controls and calculate relative day only with both dates */
  PROC SORT DATA=_adam_bds_find; BY _sa_test _sa_unit _sa_qual; RUN;
  DATA _adam_bds_matched;
    MERGE _adam_bds_find(IN=_sa_row) _adam_bds_map(IN=_sa_map);
    BY _sa_test _sa_unit _sa_qual;
    IF _sa_row;
    IF NOT _sa_map THEN CALL SYMPUTX('invalid', 1, 'L');
    LABEL paramcd = 'Parameter Code' param = 'Parameter';
    DROP _sa_:;
  RUN;
  %_spl_adjoin(adam_bds, _adam_bds_matched, &from., srcseq, _adam_bds_join)
  %IF &syserr. > 4 OR &invalid. %THEN %DO;
    %PUT %STR(ERR)OR: [adam_bds] bad data= key or date, missing subject or unmapped result;
    %PUT %STR(ERR)OR: [adam_bds]   fix: check keys, dates and map= including units.;
    %GOTO finish;
  %END;
  DATA &out.;
    SET _adam_bds_join;
    IF NMISS(adt, trtsdt) = 0 THEN DO;
      ady = adt - trtsdt;
      IF ady >= 0 THEN ady = ady + 1;
    END;
    LABEL ady = 'Analysis Relative Day';
  RUN;

  /* Step 5: keep intermediate data only on request */
  %finish:
  %IF %UPCASE(&debug.) ne YES %THEN %DO;
    PROC DATASETS LIBRARY=work NOLIST NOWARN;
      DELETE _adam_bds_:;
    QUIT;
  %END;
  %_spl_end(adam_bds, &t0., &debug.)
%MEND adam_bds;
