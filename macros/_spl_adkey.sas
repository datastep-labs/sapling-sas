/*******************************************************************************
| Macro Name    : _spl_adkey.sas
| SAS Version   : SAS 9.4
| Macro Version : 1.11.0
| Created By    : Sapling
| Date          : 13DEC2026
| License       : Commercial, DataStep Labs (see LICENSE)
|
| Macro Purpose : Defines the length of each subject identifier from both
|                 sources before a join. Use after validating their types.
| Used By       : The ADaM and SDTM derivation macros (inner part)
|
| Input Parameters :
|
| Name        Description                                         Default
|-------------------------------------------------------------------------------
| _a          The first input data set                            Required
| _b          The second input data set                           Required
|-------------------------------------------------------------------------------
|
| Output        : TEXT: A LENGTH statement for the two character keys.
|
| Example:
|
 %_spl_adkey(dm, ex)
|
|-------------------------------------------------------------------------------
| Change Log :
| Date        Programmer   Description
|-------------------------------------------------------------------------------
| 13-DEC-2026 Sapling      1.11.0: initial version.
|
*******************************************************************************/
%MACRO _spl_adkey(
     _a                   /* The first input data set */
   , _b                   /* The second input data set */
) / DES = 'Reserve the longer subject key width from both source tables';
  %LOCAL _i _id _rc _study _subj _j _k;
  %LET _study = 1;
  %LET _subj  = 1;
  %DO _i = 1 %TO 2;
    %LET _id = %SYSFUNC(OPEN(%SCAN(&_a. &_b., &_i., %STR( )), I));
    %LET _j  = %SYSFUNC(VARNUM(&_id., studyid));
    %LET _k  = %SYSFUNC(VARNUM(&_id., usubjid));

    %LET _study = %SYSFUNC(MAX(&_study., %SYSFUNC(VARLEN(&_id., &_j.))));
    %LET _subj  = %SYSFUNC(MAX(&_subj., %SYSFUNC(VARLEN(&_id., &_k.))));
    %LET _rc    = %SYSFUNC(CLOSE(&_id.));
  %END;
  LENGTH studyid $&_study. usubjid $&_subj.;
%MEND _spl_adkey;
