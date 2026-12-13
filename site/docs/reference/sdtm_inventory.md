# %sdtm_inventory

Lists the physical columns of selected SDTM members with their types, lengths, labels and formats.

**Procedure:** PROC CONTENTS, PROC SORT · **Family:** [Build ADaM from SDTM](index.md#sdtm)

[Definition](https://github.com/datastep-labs/sapling-sas/blob/main/macros/sdtm_inventory.sas) · [Lab example](https://github.com/datastep-labs/sapling-sas-lab/blob/main/macro-examples/sdtm_inventory.sas) · [QC program](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/sdtm_inventory.sas)

[Worked example](../adam/subjects.md) · [Run the pilot](../adam/workshop.md) · [Edit the metadata](../adam/metadata.md) · [Find a variable](../adam/variables.md)

## Syntax

```sas
%sdtm_inventory(
     lib     =
   , domains =
   , out     =
   , debug   = no
 )
```

## Parameters

<a id="lib"></a>`lib=`
:   Assigned library to inspect, for example sdtm. *(required)*

<a id="domains"></a>`domains=`
:   Space separated list of member names. *(required)*

<a id="out"></a>`out=`
:   Output data set for the inventory. *(required)*

<a id="debug"></a>`debug=`
:   yes: keep the work data sets _sdtm_inventory_*. *(optional, default `no`)*
    Accepts: `yes`, `no`.

## Result

The data set of `out=`: a data set with one row per domain and source column in physical order.

## Details

Use this inventory to check mappings before deriving analysis data. No subject values are read.

## Examples

The examples run on the [example data](../tutorial/index.md#the-example-data) after `examples/setup.sas`. The output under each call is the output of that run. All examples of the reference run as one program: [examples/reference.sas](https://github.com/datastep-labs/sapling-sas/blob/main/examples/reference.sas).

```sas
DATA ex_dm;
  LENGTH studyid usubjid $12;
  studyid = 'DEMO';
  usubjid = '01';
RUN;
```

<a id="ex-ex_catalog"></a>

Inspect the available columns before mapping a domain.

```sas
%sdtm_inventory(
      lib     = work
    , domains = ex_dm
    , out     = ex_catalog
 )
```

```text
ex_catalog: 2 rows
domain  variable  datatype  LENGTH  VARNUM  LABEL  FORMAT  FORMATL  FORMATD
EX_DM   STUDYID   CHAR          12       1                       0        0
EX_DM   USUBJID   CHAR          12       2                       0        0
```

## Messages

A wrong call writes the message and its fix to the log and stops. The macro also gives the [messages every macro shares](index.md#messages-every-macro-shares).

| Message | Fix |
|---|---|
| lib=&lt;lib&gt; is not assigned | give lib= an assigned library. |
| invalid or reserved out=&lt;out&gt; | use a distinct SAS member name outside &lt;prefix&gt;. |
| cannot reserve temporary tables in WORK for out=&lt;out&gt; | check USER and existing &lt;prefix&gt; or _ADJOIN_ tables. |
| cannot read data=&lt;data set&gt; | check the libref and the member name. |
| out= names an input | write the result to a separate data set. |
| reserved prefix _sa_ in data=&lt;data set&gt; | give data= a new name for &lt;col&gt;. |
| cannot add &lt;value&gt; to data=&lt;data set&gt; | use a distinct name for each new column. |
| data=&lt;data set&gt; has no &lt;value&gt; | check the input column names. |
| wrong type for &lt;value&gt; in data=&lt;data set&gt; | use a %SCAN(character numeric, &lt;i&gt;) column. |

## See also

Build ADaM from SDTM: [%sdtm_supp](sdtm_supp.md), [%adam_date](adam_date.md), [%adam_adsl](adam_adsl.md), [%adam_ae](adam_ae.md), [%adam_bds](adam_bds.md), [%adam_change](adam_change.md), [%adam_visit](adam_visit.md), [%adam_check](adam_check.md), [%adam_compare](adam_compare.md).

## Proof

Synthetic cases with expected results, ran on SAS 9.4 M9, 13DEC2026.

The examples of this page ran on SAS 9.4 M9 on 2026-12-13, with a log free of ERROR and WARNING.

[How to read a check](../adam/quality.md) · [All definitions, examples and checks](https://datastep-studio.pages.dev/sapling-book/appendix/macros/)
