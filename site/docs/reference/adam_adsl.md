# %adam_adsl

Builds a single period subject data set from DM and qualifying EX records.

**Procedure:** PROC SORT, DATA step, MERGE · **Family:** [Build ADaM from SDTM](index.md#sdtm)

[Definition](https://github.com/datastep-labs/sapling-sas/blob/main/macros/adam_adsl.sas) · [Lab example](https://github.com/datastep-labs/sapling-sas-lab/blob/main/macro-examples/adam_adsl.sas) · [QC program](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_adsl.sas)

[Worked example](../adam/subjects.md) · [Run the pilot](../adam/workshop.md) · [Edit the metadata](../adam/metadata.md) · [Find a variable](../adam/variables.md)

## Syntax

```sas
%adam_adsl(
     data    =
   , from    =
   , where   =
   , planned = arm
   , actual  = actarm
   , endrule = require
   , safety  = none
   , out     =
   , debug   = no
 )
```

## Parameters

<a id="data"></a>`data=`
:   DM with the required ADSL demographic variables. *(required)*

<a id="from"></a>`from=`
:   EX with EXSEQ, EXSTDTC and EXENDTC. *(required)*

<a id="where"></a>`where=`
:   Condition selecting qualifying EX records, including any placebo rule. *(required)*

<a id="planned"></a>`planned=`
:   Character source of planned treatment in DM. *(optional, default `arm`)*

<a id="actual"></a>`actual=`
:   Character source of actual treatment in DM. *(optional, default `actarm`)*

<a id="endrule"></a>`endrule=`
:   require: a complete end date or start: use the start when the end is absent. *(optional, default `require`)*
    Accepts: `require`, `start`.

<a id="safety"></a>`safety=`
:   none or exposed to derive SAFFL from qualifying EX. *(optional, default `none`)*
    Accepts: `none`, `exposed`.

<a id="out"></a>`out=`
:   A separate output data set. *(required)*

<a id="debug"></a>`debug=`
:   yes: keep the work data sets _adam_adsl_*. *(optional, default `no`)*
    Accepts: `yes`, `no`.

## Result

The data set of `out=`: one row per DM subject, TRT01P, TRT01A, TRTSDT, TRTEDT, FEXSEQ and LEXSEQ for source tracing, and optionally SAFFL. With endrule=start, TRTEDTF is Y if the selected end date was wholly imputed. Unexposed subjects retain missing dates.

## Details

Keeps every DM subject and separate planned and actual treatments. The caller specifies which EX records count, including the rule for placebo. Optional SAFFL uses that same rule. Exposure dates must be complete.

## Examples

The examples run on the [example data](../tutorial/index.md#the-example-data) after `examples/setup.sas`. The output under each call is the output of that run. All examples of the reference run as one program: [examples/reference.sas](https://github.com/datastep-labs/sapling-sas/blob/main/examples/reference.sas).

```sas
DATA ex_dm;
  studyid = 'DEMO';
  siteid  = '01';
  age     = 61;
  ageu    = 'YEARS';
  sex     = 'F';
  race    = 'ASIAN';
  arm     = 'Active';
  actarm  = arm;
  usubjid = 'DEMO-01';
  subjid  = '01';
  OUTPUT;
  usubjid = 'DEMO-02';
  subjid  = '02';
  OUTPUT;
RUN;
```

```sas
DATA ex_dose;
  studyid = 'DEMO';
  usubjid = 'DEMO-01';
  exseq   = 1;
  exdose  = 2;
  exstdtc = '2024-03-01';
  exendtc = '2024-03-14';
RUN;
```

<a id="ex-ex_subjects"></a>

Keep both subjects and flag only the exposed subject.

```sas
%adam_adsl(
      data   = work.ex_dm
    , from   = work.ex_dose
    , where  = (exdose > 0)
    , safety = exposed
    , out    = ex_subjects
 )
```

```text
ex_subjects: 2 rows
trt01p  trt01a  studyid  siteid  age  ageu   sex  race   arm     actarm  usubjid  subjid  trtsdt     trtedt     fexseq  lexseq  saffl
Active  Active  DEMO         01   61  YEARS  F    ASIAN  Active  Active  DEMO-01      01  01MAR2024  14MAR2024       1       1  Y
Active  Active  DEMO         01   61  YEARS  F    ASIAN  Active  Active  DEMO-02      02                                        N
```

## Messages

A wrong call writes the message and its fix to the log and stops. The macro also gives the [messages every macro shares](index.md#messages-every-macro-shares).

| Message | Fix |
|---|---|
| invalid dose dates or duplicate or missing key in from= | check EXSEQ and complete ordered exposure dates. |
| invalid data= key or treatment length | give one DM per subject, treatments up to 200 bytes. |
| invalid or reserved out=&lt;out&gt; | use a distinct SAS member name outside &lt;prefix&gt;. |
| cannot reserve temporary tables in WORK for out=&lt;out&gt; | check USER and existing &lt;prefix&gt; or _ADJOIN_ tables. |
| cannot read data=&lt;data set&gt; | check the libref and the member name. |
| out= names an input | write the result to a separate data set. |
| reserved prefix _sa_ in data=&lt;data set&gt; | give data= a new name for &lt;col&gt;. |
| cannot add &lt;value&gt; to data=&lt;data set&gt; | use a distinct name for each new column. |
| data=&lt;data set&gt; has no &lt;value&gt; | check the input column names. |
| wrong type for &lt;value&gt; in data=&lt;data set&gt; | use a %SCAN(character numeric, &lt;i&gt;) column. |

## See also

Build ADaM from SDTM: [%sdtm_inventory](sdtm_inventory.md), [%sdtm_supp](sdtm_supp.md), [%adam_date](adam_date.md), [%adam_ae](adam_ae.md), [%adam_bds](adam_bds.md), [%adam_change](adam_change.md), [%adam_visit](adam_visit.md), [%adam_check](adam_check.md), [%adam_compare](adam_compare.md).

## Proof

Synthetic cases with expected results, ran on SAS 9.4 M9, 13DEC2026.

The examples of this page ran on SAS 9.4 M9 on 2026-12-13, with a log free of ERROR and WARNING.

[How to read a check](../adam/quality.md) · [All definitions, examples and checks](https://datastep-studio.pages.dev/sapling-book/appendix/macros/)
