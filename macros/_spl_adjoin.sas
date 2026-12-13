/*******************************************************************************
| Macro Name    : _spl_adjoin.sas
| SAS Version   : SAS 9.4
| Macro Version : 1.11.0
| Created By    : Sapling
| Date          : 13DEC2026
| License       : Commercial, DataStep Labs (see LICENSE)
|
| Macro Purpose : Attaches the treatment fields of one subject record to each
|                 analysis record and checks source keys. Retains the order of
|                 the source records within each subject by sequence.
| Used By       : The single period findings and event macros (inner part)
|
| Input Parameters :
|
| Name        Description                                         Default
|-------------------------------------------------------------------------------
| _owner      The calling macro                                   Required
| _rows       The input data set                                  Required
| _sl         The subject data set                                Required
| _seq        The numeric sequence variable                       Required
| _to         The joined data set                                 Required
|-------------------------------------------------------------------------------
|
| Output        : CODE: a sorted merge. Sets the caller flag invalid to 1 if
|                 either key is missing or repeated, or a subject is unmatched.
|
| Example:
|
 %_spl_adjoin(adam_ae, ae, adsl, aeseq, _adam_ae_join)
|
|-------------------------------------------------------------------------------
| Change Log :
| Date        Programmer   Description
|-------------------------------------------------------------------------------
| 13-DEC-2026 Sapling      1.11.0: initial version.
|
*******************************************************************************/
%MACRO _spl_adjoin(
     _owner               /* The calling macro */
   , _rows                /* The input data set */
   , _sl                  /* The subject data set */
   , _seq                 /* The numeric sequence variable */
   , _to                  /* The joined data set */
) / DES = 'Check keys and attach single period subject data';
  %LOCAL rc;

  /* Step 1: the source key, including the study identifier */
  PROC SORT DATA=&_rows. OUT=_adjoin_source; BY studyid usubjid &_seq.; RUN;
  %IF &syserr. > 4 %THEN %DO;
    DATA _NULL_;
      CALL SYMPUTX('invalid', 1, 'F');
    RUN;
    %RETURN;
  %END;
  DATA _adjoin_keys;
    SET _adjoin_source;
    BY studyid usubjid &_seq.;
    IF CMISS(studyid, usubjid, &_seq.) OR NOT first.&_seq. THEN
      CALL SYMPUTX('invalid', 1, 'F');
  RUN;

  /* Step 2: subject identifiers cannot be ambiguous */
  PROC SORT DATA=&_sl.(KEEP=studyid usubjid trt01p trt01a trtsdt trtedt)
    OUT=_adjoin_subjects;
    BY studyid usubjid;
  RUN;
  DATA _adjoin_id;
    SET _adjoin_subjects;
    BY studyid usubjid;
    IF CMISS(studyid, usubjid) OR NOT FIRST.usubjid THEN CALL SYMPUTX('invalid', 1, 'F');
  RUN;

  /* Step 3: attribute treatment only for a single period study */
  DATA &_to.;
    %_spl_adkey(_adjoin_keys, _adjoin_id)
    MERGE _adjoin_keys(IN=_sa_row)
          _adjoin_id(IN=_sa_id RENAME=(trt01p = trtp trt01a = trta));
    BY studyid usubjid;
    IF _sa_row;
    IF NOT _sa_id THEN CALL SYMPUTX('invalid', 1, 'F');
    IF FIRST.usubjid THEN aseq = 0;
    aseq + 1;
    LABEL trtp = 'Planned Treatment' trta = 'Actual Treatment'
          aseq = 'Analysis Sequence Number';
  RUN;
  PROC DATASETS LIBRARY=work NOLIST NOWARN;
    DELETE _adjoin_:;
  QUIT;
%MEND _spl_adjoin;
