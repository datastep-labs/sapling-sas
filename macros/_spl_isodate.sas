/*******************************************************************************
| Macro Name    : _spl_isodate.sas
| SAS Version   : SAS 9.4
| Macro Version : 1.11.0
| Created By    : Sapling
| Date          : 13DEC2026
| License       : Commercial, DataStep Labs (see LICENSE)
|
| Macro Purpose : Reads a local calendar date without converting time zones.
|                 Accepts year, year and month, full date and a full date with
|                 ISO time. Rejects invalid calendar components.
| Used By       : The SDTM date, exposure, findings and event macros (inner
|                 part)
|
| Input Parameters :
|
| Name        Description                                         Default
|-------------------------------------------------------------------------------
| _dtc        The source character variable                       Required
| _day        The numeric date to assign                          Required
| _flag       The imputation flag to assign                       Required
| _rule       none, first or last for a partial date              Optional
|-------------------------------------------------------------------------------
|
| Output        : CODE: a DATA step fragment. Sets _sa_invalid on malformed
|                 input and records the precision of imputation.
|
| Example:
|
 %_spl_isodate(vsdtc, adt, adtf, _rule=none)
|
|-------------------------------------------------------------------------------
| Change Log :
| Date        Programmer   Description
|-------------------------------------------------------------------------------
| 13-DEC-2026 Sapling      1.11.0: initial version.
|
*******************************************************************************/
%MACRO _spl_isodate(
     _dtc                /* The source character variable */
   , _day                /* The numeric date to assign */
   , _flag               /* The imputation flag to assign */
   , _rule =             /* none, first or last for a partial date */
) / DES = 'Read an ISO date with explicit partial date handling';
  LENGTH &_flag. $1 _sa_iso $200;
  CALL MISSING(&_day., &_flag.);
  _sa_iso = STRIP(&_dtc.);
  IF LENGTHN(&_dtc.) > 200 THEN _sa_invalid = 1;
  ELSE IF NOT MISSING(_sa_iso) THEN DO;
    IF PRXMATCH('/^\d{4}(-\d{2})?$/', STRIP(_sa_iso)) THEN DO;
      IF LENGTH(_sa_iso) = 4 THEN DO;
        _sa_first = INPUT(CATS(_sa_iso, '-01-01'), ?? YYMMDD10.);
        IF NOT MISSING(_sa_first) THEN _sa_last = INTNX('YEAR', _sa_first, 0, 'E');
      END;
      ELSE DO;
        _sa_first = INPUT(CATS(_sa_iso, '-01'), ?? YYMMDD10.);
        IF NOT MISSING(_sa_first) THEN _sa_last = INTNX('MONTH', _sa_first, 0, 'E');
      END;
      IF MISSING(_sa_first) THEN _sa_invalid = 1;
      %IF %UPCASE(&_rule.) = FIRST OR %UPCASE(&_rule.) = LAST %THEN %DO;
        &_day. = _sa_&_rule.;
        &_flag. = IFC(LENGTH(_sa_iso) = 4, 'M', 'D');
      %END;
    END;
    ELSE IF PRXMATCH('/^\d{4}-\d{2}-\d{2}$/', STRIP(_sa_iso)) OR
      PRXMATCH(CATS('/^\d{4}-\d{2}-\d{2}T([01]\d|2[0-3])',
        '(:[0-5]\d(:[0-5]\d(\.\d+)?)?)?(Z|[+-]([01]\d|2[0-3]):[0-5]\d)?$/'),
        STRIP(_sa_iso)) THEN DO;
      &_day. = INPUT(SUBSTR(_sa_iso, 1, 10), ?? YYMMDD10.);
      IF MISSING(&_day.) THEN _sa_invalid = 1;
    END;
    ELSE _sa_invalid = 1;
  END;
%MEND _spl_isodate;
