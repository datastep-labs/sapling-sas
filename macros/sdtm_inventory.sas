/*******************************************************************************
| Macro Name    : sdtm_inventory.sas
| SAS Version   : SAS 9.4
| Macro Version : 1.11.0
| Created By    : Sapling
| Date          : 13DEC2026
| License       : Commercial, DataStep Labs (see LICENSE)
|
| Macro Purpose : Lists the physical columns of selected SDTM members with
|                 their types, lengths, labels and formats. Use this inventory
|                 to check mappings before deriving analysis data. No subject
|                 values are read.
| Procedure     : PROC CONTENTS, PROC SORT
| Proven        : Synthetic cases with expected results, ran on SAS 9.4 M9,
|                 13DEC2026
|
| Input Parameters :
|
| Name        Description                                         Default
|-------------------------------------------------------------------------------
| lib         Assigned library to inspect, for example sdtm       Required
| domains     Space separated list of member names                Required
| out         Output data set for the inventory                   Required
| debug       yes: keep the work data sets _sdtm_inventory_*      no
|-------------------------------------------------------------------------------
|
| Output        : OUT: a data set with one row per domain and source column in
|                 physical order.
|
| Example:
|
 DATA ex_dm;
   LENGTH studyid usubjid $12;
   studyid = 'DEMO';
   usubjid = '01';
 RUN;
 * Inspect the available columns before mapping a domain.;
 %sdtm_inventory(
      lib     = work
    , domains = ex_dm
    , out     = ex_catalog
 )
|
|-------------------------------------------------------------------------------
| Change Log :
| Date        Programmer   Description
|-------------------------------------------------------------------------------
| 13-DEC-2026 Sapling      1.11.0: initial version.
|
*******************************************************************************/
%MACRO sdtm_inventory(
     lib     =             /* Assigned library to inspect, for example sdtm */
   , domains =             /* Space separated list of member names */
   , out     =             /* Output data set for the inventory */
   , debug   = no          /* yes: keep the work data sets _sdtm_inventory_* */
) / DES = 'Inventory selected source columns without subject data';
  %LOCAL t0 i mem;
  %LET t0 = %_spl_begin(sdtm_inventory);

  /* Step 1: the parameters and input columns */
  %IF not %_spl_need(sdtm_inventory, lib domains out) %THEN %RETURN;
  %IF not %_spl_oneof(sdtm_inventory, debug, yes no) %THEN %RETURN;
  %IF not %_spl_adwork(sdtm_inventory, &out.) %THEN %RETURN;
  %IF %SYSFUNC(LIBREF(&lib.)) %THEN %DO;
    %PUT %STR(ERR)OR: [sdtm_inventory] lib=&lib. is not assigned;
    %PUT %STR(ERR)OR: [sdtm_inventory]   fix: give lib= an assigned library.;
    %RETURN;
  %END;

  /* Step 2: inspect only the requested members */
  %DO i = 1 %TO %SYSFUNC(COUNTW(&domains., %STR( )));
    %LET mem = %SCAN(&domains., &i., %STR( ));
    %IF not %_spl_adam(sdtm_inventory, &lib..&mem., _out=&out.) %THEN %GOTO finish;
    PROC CONTENTS DATA=&lib..&mem. OUT=_sdtm_inventory_one NOPRINT;
    RUN;
    %IF &syserr. > 4 %THEN %GOTO finish;
    DATA _sdtm_inventory_d&i.;
      LENGTH domain variable $32 datatype $4;
      SET _sdtm_inventory_one;
      domain   = UPCASE(memname);
      variable = UPCASE(name);
      datatype = IFC(type = 1, 'NUM', 'CHAR');
      KEEP domain variable datatype length label format formatl formatd varnum;
    RUN;
  %END;

  /* Step 3: list columns in their input order */
  DATA _sdtm_inventory_all;
    SET _sdtm_inventory_d1 - _sdtm_inventory_d%EVAL(&i. - 1);
  RUN;
  PROC SORT DATA=_sdtm_inventory_all OUT=&out. NODUPKEY; BY domain varnum; RUN;

  /* Step 4: keep intermediate data only on request */
  %finish:
  %IF %UPCASE(&debug.) ne YES %THEN %DO;
    PROC DATASETS LIBRARY=work NOLIST NOWARN;
      DELETE _sdtm_inventory_:;
    QUIT;
  %END;
  %_spl_end(sdtm_inventory, &t0., &debug.)
%MEND sdtm_inventory;
