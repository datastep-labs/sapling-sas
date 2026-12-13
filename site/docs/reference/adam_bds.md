# %adam_bds

Builds observed single period BDS records from an SDTM findings domain such as VS or LB.

**Procedure:** PROC SORT, DATA step, MERGE · **Family:** [Build ADaM from SDTM](index.md#sdtm)

[Definition](https://github.com/datastep-labs/sapling-sas/blob/main/macros/adam_bds.sas) · [Lab example](https://github.com/datastep-labs/sapling-sas-lab/blob/main/macro-examples/adam_bds.sas) · [QC program](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_bds.sas)

[Worked example](../adam/findings.md) · [Run the pilot](../adam/workshop.md) · [Edit the metadata](../adam/metadata.md) · [Find a variable](../adam/variables.md)

## Syntax

```sas
%adam_bds(
     data   =
   , from   =
   , where  =
   , domain =
   , map    =
   , qual   =
   , kind   = numeric
   , out    =
   , debug  = no
 )
```

## Parameters

<a id="data"></a>`data=`
:   The input SDTM findings domain. *(required)*

<a id="from"></a>`from=`
:   Single period ADSL with TRT01P, TRT01A, TRTSDT and TRTEDT. *(required)*

<a id="where"></a>`where=`
:   Condition selecting the findings to map. *(optional)*

<a id="domain"></a>`domain=`
:   Two letter domain prefix, for example VS or LB. *(required)*

<a id="map"></a>`map=`
:   Data set with character TESTCD, UNIT, PARAMCD, PARAM and optionally QUALVAL. *(required)*

<a id="qual"></a>`qual=`
:   Character qualifier such as vspos to match to QUALVAL. *(optional)*

<a id="kind"></a>`kind=`
:   Numeric for standard numeric results or character for standard character results. *(optional, default `numeric`)*
    Accepts: `numeric`, `character`.

<a id="out"></a>`out=`
:   A separate output data set. *(required)*

<a id="debug"></a>`debug=`
:   yes: keep the work data sets _adam_bds_*. *(optional, default `no`)*
    Accepts: `yes`, `no`.

## Result

The data set of `out=`: a data set retaining the source, with ASEQ, PARAMCD, PARAM, AVAL or AVALC, ADT, ADY, TRTP, TRTA, TRTSDT, TRTEDT, SRCDOM, SRCVAR and SRCSEQ. A partial date leaves ADT and ADY missing.

## Details

The mapping explicitly identifies each analysis parameter by test, standardized unit and optionally a qualifier. Accepts one standardized value type per call. Stops on duplicate source keys, ambiguous mappings or unmatched records.

## Examples

The examples run on the [example data](../tutorial/index.md#the-example-data) after `examples/setup.sas`. The output under each call is the output of that run. All examples of the reference run as one program: [examples/reference.sas](https://github.com/datastep-labs/sapling-sas/blob/main/examples/reference.sas).

```sas
DATA ex_sl;
  studyid = 'DEMO';
  usubjid = '01';
  trt01p  = 'Active';
  trt01a  = 'Active';
  trtsdt  = '01MAR2024'D;
  trtedt  = '31MAR2024'D;
RUN;
```

```sas
DATA ex_vs;
  studyid  = 'DEMO';
  usubjid  = '01';
  vsseq    = 3;
  vstestcd = 'SYSBP';
  vsstresn = 132;
  vsstresu = 'mmHg';
  vsdtc    = '2024-03-08';
RUN;
```

```sas
DATA ex_map;
  testcd  = 'SYSBP';
  unit    = 'mmHg';
  paramcd = 'SBP';
  param   = 'Systolic Blood Pressure (mmHg)';
RUN;
```

<a id="ex-ex_bds"></a>

Map an observed result to a parameter with units.

```sas
%adam_bds(
      data   = work.ex_vs
    , from   = work.ex_sl
    , domain = VS
    , map    = ex_map
    , out    = ex_bds
 )
```

```text
ex_bds: 1 row
srcdom  srcvar    studyid  usubjid  vsseq  vstestcd  vsstresn  vsstresu  vsdtc       srcseq  aval  adt        paramcd  param                           trtp    trta    trtsdt  trtedt  aseq  ady
VS      VSSTRESN  DEMO          01      3  SYSBP          132  mmHg      2024-03-08       3   132  08MAR2024  SBP      Systolic Blood Pressure (mmHg)  Active  Active   23436   23466     1    8
```

## Messages

A wrong call writes the message and its fix to the log and stops. The macro also gives the [messages every macro shares](index.md#messages-every-macro-shares).

| Message | Fix |
|---|---|
| invalid domain=&lt;domain&gt; | give domain= a two letter prefix. |
| ambiguous or invalid map=&lt;map&gt; | give each key one valid PARAMCD and unique PARAM. |
| bad data= key or date, missing subject or unmapped result | check keys, dates and map= including units. |
| invalid or reserved out=&lt;out&gt; | use a distinct SAS member name outside &lt;prefix&gt;. |
| cannot reserve temporary tables in WORK for out=&lt;out&gt; | check USER and existing &lt;prefix&gt; or _ADJOIN_ tables. |
| cannot read data=&lt;data set&gt; | check the libref and the member name. |
| out= names an input | write the result to a separate data set. |
| reserved prefix _sa_ in data=&lt;data set&gt; | give data= a new name for &lt;col&gt;. |
| cannot add &lt;value&gt; to data=&lt;data set&gt; | use a distinct name for each new column. |
| data=&lt;data set&gt; has no &lt;value&gt; | check the input column names. |
| wrong type for &lt;value&gt; in data=&lt;data set&gt; | use a %SCAN(character numeric, &lt;i&gt;) column. |

## See also

Build ADaM from SDTM: [%sdtm_inventory](sdtm_inventory.md), [%sdtm_supp](sdtm_supp.md), [%adam_date](adam_date.md), [%adam_adsl](adam_adsl.md), [%adam_ae](adam_ae.md), [%adam_change](adam_change.md), [%adam_visit](adam_visit.md), [%adam_check](adam_check.md), [%adam_compare](adam_compare.md).

## Proof

Synthetic cases with expected results, ran on SAS 9.4 M9, 13DEC2026.

The examples of this page ran on SAS 9.4 M9 on 2026-12-13, with a log free of ERROR and WARNING.

[How to read a check](../adam/quality.md) · [All definitions, examples and checks](https://datastep-studio.pages.dev/sapling-book/appendix/macros/)
