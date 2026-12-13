/*******************************************************************************
| Macro Name    : adam_ae.sas
| SAS Version   : SAS 9.4
| Macro Version : 1.11.0
| Created By    : Sapling
| Date          : 13DEC2026
| License       : Commercial, DataStep Labs (see LICENSE)
|
| Macro Purpose : Builds a single period adverse event analysis data set from
|                 AE and ADSL. Keeps AESEQ, the original terms and date text.
|                 By default no treatment emergent rule is assumed. The
|                 optional onset rule uses the inclusive interval from first
|                 exposure through the specified number of days after last
|                 exposure. It does not assess worsening or causality.
| Procedure     : PROC SORT, DATA step, MERGE
| Proven        : Synthetic cases with expected results, ran on SAS 9.4 M9,
|                 13DEC2026
|
| Input Parameters :
|
| Name        Description                                         Default
|-------------------------------------------------------------------------------
| data        AE with AESEQ, AESTDTC and AEENDTC                  Required
| from        Single period ADSL with exposure dates              Required
| days        none or a nonnegative integer for the onset window  none
|             after last exposure
| out         A separate output data set                          Required
| debug       yes: keep the work data sets _adam_ae_*             no
|-------------------------------------------------------------------------------
|
| Output        : OUT: a data set with the original AE record, ASEQ, TRTP,
|                 TRTA, TRTSDT, TRTEDT, ASTDT, AENDT, ASTDY and AENDY. With
|                 days=, TRTEMFL is Y or N for evaluable onset, blank with
|                 TEUNKFL=Y for unknown dates.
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
 DATA ex_ae;
   studyid = 'DEMO';
   usubjid = '01';
   aeseq   = 7;
   aeterm  = 'Example event';
   aestdtc = '2024-04-04';
   aeendtc = '2024-04-05';
 RUN;
 * Use the prespecified seven day follow up interval.;
 %adam_ae(
      data = work.ex_ae
    , from = work.ex_sl
    , days = 7
    , out  = ex_events
 )
|
|-------------------------------------------------------------------------------
| Change Log :
| Date        Programmer   Description
|-------------------------------------------------------------------------------
| 13-DEC-2026 Sapling      1.11.0: initial version.
|
*******************************************************************************/
%MACRO adam_ae(
     data  =             /* AE with AESEQ, AESTDTC and AEENDTC */
   , from  =             /* Single period ADSL with exposure dates */
   , days  = none        /* Days after last exposure or none */
   , out   =             /* A separate output data set */
   , debug = no          /* yes: keep the work data sets _adam_ae_* */
) / DES = 'Attach treatment and analysis dates to adverse events';
  %LOCAL t0 invalid;
  %LET t0 = %_spl_begin(adam_ae);

  /* Step 1: the parameters and input columns */
  %IF not %_spl_need(adam_ae, data from out) %THEN %RETURN;
  %IF not %_spl_oneof(adam_ae, debug, yes no) %THEN %RETURN;
  %IF not %_spl_adwork(adam_ae, &out.) %THEN %RETURN;
  %IF not %_spl_need(adam_ae, days) %THEN %RETURN;
  %IF %UPCASE(&days.) ne NONE %THEN %DO;
    %IF %SYSFUNC(NOTDIGIT(&days.)) OR %LENGTH(&days.) > 5 %THEN %DO;
      %PUT %STR(ERR)OR: [adam_ae] invalid days=&days.;
      %PUT %STR(ERR)OR: [adam_ae]   fix: give days=none or an integer from 0 to 99999.;
      %RETURN;
    %END;
  %END;
  %IF not %_spl_adam(adam_ae, &data., _char=studyid usubjid aestdtc aeendtc,
    _num=aeseq, _out=&out.,
    _new=aseq trtp trta trtsdt trtedt astdt aendt astdy aendy trtemfl teunkfl) %THEN %RETURN;
  %IF not %_spl_adam(adam_ae, &from., _char=studyid usubjid trt01p trt01a,
    _num=trtsdt trtedt, _out=&out.) %THEN %RETURN;

  /* Step 2: complete event dates and days relative to first exposure */
  %LET invalid = 0;
  %_spl_adjoin(adam_ae, &data., &from., aeseq, _adam_ae_join)
  %IF &syserr. > 4 %THEN %GOTO finish;
  DATA _adam_ae_events;
    SET _adam_ae_join;
    FORMAT astdt aendt DATE9.;
    LABEL astdt = 'Analysis Start Date'         aendt = 'Analysis End Date'
          astdy = 'Analysis Start Relative Day' aendy = 'Analysis End Relative Day';
    _sa_invalid = 0;
    %_spl_isodate(aestdtc, astdt, _sa_sf, _rule=none)
    %_spl_isodate(aeendtc, aendt, _sa_ef, _rule=none)
    IF _sa_invalid OR (NMISS(astdt, aendt) = 0 AND aendt < astdt)
       OR (NMISS(trtsdt, trtedt) = 0 AND trtedt < trtsdt) THEN CALL SYMPUTX('invalid', 1, 'L');
    IF NMISS(astdt, trtsdt) = 0 THEN DO;
      astdy = astdt - trtsdt;
      IF astdy >= 0 THEN astdy = astdy + 1;
    END;
    IF NMISS(aendt, trtsdt) = 0 THEN DO;
      aendy = aendt - trtsdt;
      IF aendy >= 0 THEN aendy = aendy + 1;
    END;
    %IF %UPCASE(&days.) ne NONE %THEN %DO;
      LENGTH trtemfl teunkfl $1;
      LABEL trtemfl = 'Treatment Emergent Analysis Flag'
            teunkfl = 'Unknown Treatment Emergence Flag';
           IF NMISS(astdt, trtsdt, trtedt)                 THEN teunkfl = 'Y';
      ELSE IF trtsdt <= astdt AND astdt <= trtedt + &days. THEN trtemfl = 'Y';
      ELSE                                                      trtemfl = 'N';
    %END;
    DROP _sa_:;
  RUN;

  /* Step 3: never publish an unmatched or ambiguous event */
  %IF &syserr. > 4 OR &invalid. %THEN %DO;
    %PUT %STR(ERR)OR: [adam_ae] invalid data= event or subject record;
    %PUT %STR(ERR)OR: [adam_ae]   fix: check unique keys, matching subjects and date order.;
    %GOTO finish;
  %END;
  DATA &out.(LABEL='Adverse Events Analysis Dataset');
    SET _adam_ae_events;
  RUN;

  /* Step 4: keep intermediate data only on request */
  %finish:
  %IF %UPCASE(&debug.) ne YES %THEN %DO;
    PROC DATASETS LIBRARY=work NOLIST NOWARN;
      DELETE _adam_ae_:;
    QUIT;
  %END;
  %_spl_end(adam_ae, &t0., &debug.)
%MEND adam_ae;
