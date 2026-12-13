/*******************************************************************************
| Macro Name    : _spl_adwork.sas
| SAS Version   : SAS 9.4
| Macro Version : 1.11.0
| Created By    : Sapling
| Date          : 13DEC2026
| License       : Commercial, DataStep Labs (see LICENSE)
|
| Macro Purpose : Refuses a derivation if one level names may write outside
|                 WORK, a scratch name is already in use, or the output is a
|                 scratch name. Checks before the calling macro creates or
|                 deletes any tables.
| Used By       : The ADaM and SDTM derivation macros (inner part)
|
| Input Parameters :
|
| Name        Description                                         Default
|-------------------------------------------------------------------------------
| _macro      The calling macro                                   Required
| _out        The separate output data set                        Required
|-------------------------------------------------------------------------------
|
| Output        : TEXT: 1 on success or 0 on a conflict, with a diagnostic.
|
| Example:
|
 %IF not %_spl_adwork(adam_date, adt_out) %THEN %RETURN;
|
|-------------------------------------------------------------------------------
| Change Log :
| Date        Programmer   Description
|-------------------------------------------------------------------------------
| 13-DEC-2026 Sapling      1.11.0: initial version.
|
*******************************************************************************/
%MACRO _spl_adwork(
     _macro               /* The calling macro */
   , _out                 /* The separate output data set */
) / DES = 'Reserve scratch data sets without overwriting existing tables';
  %LOCAL _ok _id _rc _prefix _more _dest _name;
  %LET _ok     = 1;
  %LET _prefix = _%UPCASE(&_macro.)_;
  %LET _dest   = %UPCASE(%SUPERQ(_out));
  %LET _name   = %QSCAN(&_dest., -1, %STR(.));
  %IF not %SYSFUNC(PRXMATCH(%STR(/^([A-Z_]\w{0,7}\.)?[A-Z_]\w{0,31}$/), &_dest.))
      OR %INDEX(&_name., &_prefix.) = 1 OR &_name. = _NULL_ OR &_name. = _LAST_ %THEN %DO;
    %PUT %STR(ERR)OR: [&_macro.] invalid or reserved out=&_out.;
    %PUT %STR(ERR)OR: [&_macro.]   fix: use a distinct SAS member name outside &_prefix..;
    0
    %RETURN;
  %END;
  %IF %SYSFUNC(LIBREF(USER)) = 0 %THEN %LET _ok = 0;
  %IF %LENGTH(%SYSFUNC(GETOPTION(USER))) %THEN %DO;
    %IF %UPCASE(%SYSFUNC(GETOPTION(USER))) ne WORK %THEN %LET _ok = 0;
  %END;
  %IF %UPCASE(&_macro.) = ADAM_BDS OR %UPCASE(&_macro.) = ADAM_AE %THEN %DO;
    %LET _more = OR INDEX(memname, "_ADJOIN_") = 1;
    %IF %INDEX(&_name., _ADJOIN_) = 1 %THEN %LET _ok = 0;
  %END;
  %LET _id = %SYSFUNC(OPEN(sashelp.vmember(WHERE=(libname='WORK' AND
    memtype IN ('DATA','VIEW') AND (INDEX(memname, "&_prefix.") = 1 &_more.)))));
  %IF &_id. %THEN %DO;
    %IF %SYSFUNC(FETCH(&_id.)) = 0 %THEN %LET _ok = 0;
    %LET _rc = %SYSFUNC(CLOSE(&_id.));
  %END;
  %ELSE %LET _ok = 0;
  %IF not &_ok. %THEN %DO;
    %PUT %STR(ERR)OR: [&_macro.] cannot reserve temporary tables in WORK for out=&_out.;
    %PUT %STR(ERR)OR: [&_macro.]   fix: check USER and existing &_prefix. or _ADJOIN_ tables.;
  %END;
  &_ok.
%MEND _spl_adwork;
