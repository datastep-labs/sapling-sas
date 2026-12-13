/*******************************************************************************
| Macro Name    : adam_date.sas
| SAS Version   : SAS 9.4
| Macro Version : 1.11.0
| Created By    : Sapling
| Date          : 13DEC2026
| License       : Commercial, DataStep Labs (see LICENSE)
|
| Macro Purpose : Derives a numeric analysis date from an ISO 8601 SDTM date or
|                 local timestamp. Partial dates stay missing unless the caller
|                 selects the first or last possible date. Invalid dates stop
|                 the call. With an anchor, the anchor is day 1 and the
|                 preceding day is -1.
| Procedure     : DATA step
| Proven        : Synthetic cases with expected results, ran on SAS 9.4 M9,
|                 13DEC2026
|
| Input Parameters :
|
| Name        Description                                         Default
|-------------------------------------------------------------------------------
| data        The source data set                                 Required
| date        Character date column such as aestdtc               Required
| anchor      Numeric reference date such as trtsdt               Optional
| partial     none, first or last for an incomplete date          none
| day         New numeric date column                             adt
| flagvar     New imputation flag, M for year and D for month     adtf
|             precision
| relday      New relative day column when anchor= is given       ady
| out         A separate output data set                          Required
| debug       yes: keep the work data sets _adam_date_*           no
|-------------------------------------------------------------------------------
|
| Output        : OUT: the input data set with the date, imputation flag and
|                 optional relative day. Original date text is preserved.
|
| Example:
|
 DATA ex_dates;
   aestdtc = '2024-02';
   trtsdt  = '01MAR2024'D;
 RUN;
 * Use month end for an explicitly specified sensitivity analysis.;
 %adam_date(
      data    = work.ex_dates
    , date    = aestdtc
    , anchor  = trtsdt
    , partial = last
    , day     = astdt
    , flagvar = astdtf
    , relday  = astdy
    , out     = ex_dated
 )
|
|-------------------------------------------------------------------------------
| Change Log :
| Date        Programmer   Description
|-------------------------------------------------------------------------------
| 13-DEC-2026 Sapling      1.11.0: initial version.
|
*******************************************************************************/
%MACRO adam_date(
     data    =             /* The source data set */
   , date    =             /* Character date column such as aestdtc */
   , anchor  =             /* Numeric reference date such as trtsdt */
   , partial = none        /* none, first or last for an incomplete date */
   , day     = adt         /* New numeric date column */
   , flagvar = adtf        /* New imputation flag */
   , relday  = ady         /* New relative day column when anchor= is given */
   , out     =             /* A separate output data set */
   , debug   = no          /* yes: keep the work data sets _adam_date_* */
) / DES = 'Convert SDTM dates and derive analysis days';
  %LOCAL t0 invalid;
  %LET t0 = %_spl_begin(adam_date);

  /* Step 1: the parameters and input columns */
  %IF not %_spl_need(adam_date, data date out) %THEN %RETURN;
  %IF not %_spl_oneof(adam_date, debug, yes no) %THEN %RETURN;
  %IF not %_spl_adwork(adam_date, &out.) %THEN %RETURN;
  %IF not %_spl_oneof(adam_date, partial, none first last) %THEN %RETURN;
  %IF not %_spl_need(adam_date, day flagvar relday) %THEN %RETURN;
  %IF not %_spl_adam(adam_date, &data., _char=&date., _num=&anchor.,
    _new=&day. &flagvar. &relday., _out=&out.) %THEN %RETURN;

  /* Step 2: preserve the recorded date and calculate the selected precision */
  %LET invalid = 0;
  DATA _adam_date_rows;
    SET &data.;
    FORMAT &day. DATE9.;
    _sa_invalid = 0;
    %_spl_isodate(&date., &day., &flagvar., _rule=&partial.)
    %IF %LENGTH(&anchor.) %THEN %DO;
      IF NMISS(&day., &anchor.) = 0 THEN DO;
        &relday. = &day. - &anchor.;
        IF &relday. >= 0 THEN &relday. = &relday. + 1;
      END;
    %END;
    IF _sa_invalid THEN CALL SYMPUTX('invalid', 1, 'L');
    DROP _sa_:;
  RUN;

  /* Step 3: never publish a partial conversion */
  %IF &syserr. > 4 OR &invalid. %THEN %DO;
    %PUT %STR(ERR)OR: [adam_date] invalid ISO date or timestamp in date=&date.;
    %PUT %STR(ERR)OR: [adam_date]   fix: check the value and the calendar date.;
    %GOTO finish;
  %END;
  DATA &out.;
    SET _adam_date_rows;
  RUN;

  /* Step 4: keep intermediate data only on request */
  %finish:
  %IF %UPCASE(&debug.) ne YES %THEN %DO;
    PROC DATASETS LIBRARY=work NOLIST NOWARN;
      DELETE _adam_date_:;
    QUIT;
  %END;
  %_spl_end(adam_date, &t0., &debug.)
%MEND adam_date;
