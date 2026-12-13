/*******************************************************************************
| Macro Name    : _spl_adam.sas
| SAS Version   : SAS 9.4
| Macro Version : 1.11.0
| Created By    : Sapling
| Date          : 13DEC2026
| License       : Commercial, DataStep Labs (see LICENSE)
|
| Macro Purpose : Checks the input type and the columns a derivation needs
|                 before reading records. A new variable cannot silently
|                 overwrite a source column. The _sa_ prefix belongs to the
|                 derivation.
| Used By       : The ADaM and SDTM derivation macros (inner part)
|
| Input Parameters :
|
| Name        Description                                         Default
|-------------------------------------------------------------------------------
| _macro      The calling macro                                   Required
| _ds         The source data set                                 Required
| _char       Required character columns                          Optional
| _num        Required numeric columns                            Optional
| _vars       Required columns of either type                     Optional
| _new        New column names to reserve                         Optional
| _out        The separate output data set                        Optional
|-------------------------------------------------------------------------------
|
| Output        : TEXT: 1 on success or 0 on a conflict, with a diagnostic.
|
| Example:
|
 %IF not %_spl_adam(adam_date, vs, _char=vsdtc, _new=adt) %THEN %RETURN;
|
|-------------------------------------------------------------------------------
| Change Log :
| Date        Programmer   Description
|-------------------------------------------------------------------------------
| 13-DEC-2026 Sapling      1.11.0: initial version.
|
*******************************************************************************/
%MACRO _spl_adam(
     _macro               /* The calling macro */
   , _ds                  /* The source data set */
   , _char  =             /* Required character columns */
   , _num   =             /* Required numeric columns */
   , _vars  =             /* Required columns of either type */
   , _new   =             /* New column names to reserve */
   , _out   =             /* The separate output data set */
) / DES = 'Check the inputs and reserved names of a derivation';
  %LOCAL _id _i _j _k _v _kind _list _seen _ok _rc _in _to _col;
  %LET _ok = 1;
  %LET _id = %SYSFUNC(OPEN(&_ds., I));
  %IF not &_id. %THEN %DO;
    %PUT %STR(ERR)OR: [&_macro.] cannot read data=&_ds.;
    %PUT %STR(ERR)OR: [&_macro.]   fix: check the libref and the member name.;
    0
    %RETURN;
  %END;

  %LET _in = %SYSFUNC(ATTRC(&_id., LIB)).%SYSFUNC(ATTRC(&_id., MEM));
  %IF %LENGTH(&_out.) %THEN %DO;
    %LET _to = %UPCASE(&_out.);
    %IF not %INDEX(&_to., .) %THEN %LET _to = WORK.&_to.;
    %IF %UPCASE(&_in.) = &_to. OR %UPCASE(&_ds.) = %UPCASE(&_out.) %THEN %DO;
      %PUT %STR(ERR)OR: [&_macro.] out= names an input;
      %PUT %STR(ERR)OR: [&_macro.]   fix: write the result to a separate data set.;
      %LET _ok = 0;
    %END;
  %END;
  %DO _j = 1 %TO %SYSFUNC(ATTRN(&_id., NVARS));
    %LET _col = %QUPCASE(%SYSFUNC(VARNAME(&_id., &_j.)));
    %IF %INDEX(&_col., _SA_) = 1 %THEN %DO;
      %PUT %STR(ERR)OR: [&_macro.] reserved prefix _sa_ in data=&_ds.;
      %PUT %STR(ERR)OR: [&_macro.]   fix: give data= a new name for &_col..;
      %LET _ok = 0;
    %END;
  %END;
  %DO _i = 1 %TO 4;
    %LET _kind = %SCAN(_char _num _vars _new, &_i.);
    %LET _list = %QUPCASE(%SUPERQ(&_kind.));
    %DO _j = 1 %TO %SYSFUNC(COUNTW(&_list.%STR( ), %STR( )));
      %LET _v = %QSCAN(&_list., &_j., %STR( ));
      %LET _k = %SYSFUNC(VARNUM(&_id., &_v.));
      %IF &_i. = 4 %THEN %DO;
        %IF &_k. OR not %SYSFUNC(NVALID(&_v., V7)) OR %INDEX(&_v., _SA_) = 1
            OR %INDEX(%STR( )&_seen.%STR( ), %STR( )&_v.%STR( )) %THEN %DO;
          %PUT %STR(ERR)OR: [&_macro.] cannot add &_v. to data=&_ds.;
          %PUT %STR(ERR)OR: [&_macro.]   fix: use a distinct name for each new column.;
          %LET _ok = 0;
        %END;
        %LET _seen = &_seen. &_v.;
      %END;
      %ELSE %IF not &_k. %THEN %DO;
        %PUT %STR(ERR)OR: [&_macro.] data=&_ds. has no &_v.;
        %PUT %STR(ERR)OR: [&_macro.]   fix: check the input column names.;
        %LET _ok = 0;
      %END;
      %ELSE %IF &_i. < 3 %THEN %DO;
        %IF %SYSFUNC(VARTYPE(&_id., &_k.)) ne %SCAN(C N, &_i.) %THEN %DO;
          %PUT %STR(ERR)OR: [&_macro.] wrong type for &_v. in data=&_ds.;
          %PUT %STR(ERR)OR: [&_macro.]   fix: use a %SCAN(character numeric, &_i.) column.;
          %LET _ok = 0;
        %END;
      %END;
    %END;
  %END;
  %LET _rc = %SYSFUNC(CLOSE(&_id.));
  &_ok.
%MEND _spl_adam;
