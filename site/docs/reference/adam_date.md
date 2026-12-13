# %adam_date

Derives a numeric analysis date from an ISO 8601 SDTM date or local timestamp.

**Procedure:** DATA step · **Family:** [Build ADaM from SDTM](index.md#sdtm)

[Definition](https://github.com/datastep-labs/sapling-sas/blob/main/macros/adam_date.sas) · [Lab example](https://github.com/datastep-labs/sapling-sas-lab/blob/main/macro-examples/adam_date.sas) · [QC program](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_date.sas)

[Worked example](../adam/subjects.md) · [Run the pilot](../adam/workshop.md) · [Edit the metadata](../adam/metadata.md) · [Find a variable](../adam/variables.md)

## Syntax

```sas
%adam_date(
     data    =
   , date    =
   , anchor  =
   , partial = none
   , day     = adt
   , flagvar = adtf
   , relday  = ady
   , out     =
   , debug   = no
 )
```

## Parameters

<a id="data"></a>`data=`
:   The source data set. *(required)*

<a id="date"></a>`date=`
:   Character date column such as aestdtc. *(required)*

<a id="anchor"></a>`anchor=`
:   Numeric reference date such as trtsdt. *(optional)*

<a id="partial"></a>`partial=`
:   none, first or last for an incomplete date. *(optional, default `none`)*
    Accepts: `none`, `first`, `last`.

<a id="day"></a>`day=`
:   New numeric date column. *(optional, default `adt`)*

<a id="flagvar"></a>`flagvar=`
:   New imputation flag, M for year and D for month precision. *(optional, default `adtf`)*

<a id="relday"></a>`relday=`
:   New relative day column when `anchor=` is given. *(optional, default `ady`)*

<a id="out"></a>`out=`
:   A separate output data set. *(required)*

<a id="debug"></a>`debug=`
:   yes: keep the work data sets _adam_date_*. *(optional, default `no`)*
    Accepts: `yes`, `no`.

## Result

The data set of `out=`: the input data set with the date, imputation flag and optional relative day. Original date text is preserved.

## Details

Partial dates stay missing unless the caller selects the first or last possible date. Invalid dates stop the call. With an anchor, the anchor is day 1 and the preceding day is -1.

## Examples

The examples run on the [example data](../tutorial/index.md#the-example-data) after `examples/setup.sas`. The output under each call is the output of that run. All examples of the reference run as one program: [examples/reference.sas](https://github.com/datastep-labs/sapling-sas/blob/main/examples/reference.sas).

```sas
DATA ex_dates;
  aestdtc = '2024-02';
  trtsdt  = '01MAR2024'D;
RUN;
```

<a id="ex-ex_dated"></a>

Use month end for an explicitly specified sensitivity analysis.

```sas
%adam_date(
      data    = work.ex_dates
    , date    = aestdtc
    , anchor  = trtsdt
    , partial = last
    , day     = astdt
    , flagvar = astdtf
    , relday  = astdy
    , out     = ex_dated
 )
```

```text
ex_dated: 1 row
aestdtc  trtsdt  astdt      astdtf  astdy
2024-02   23436  29FEB2024  D          -1
```

## Messages

A wrong call writes the message and its fix to the log and stops. The macro also gives the [messages every macro shares](index.md#messages-every-macro-shares).

| Message | Fix |
|---|---|
| invalid ISO date or timestamp in date=&lt;date&gt; | check the value and the calendar date. |
| invalid or reserved out=&lt;out&gt; | use a distinct SAS member name outside &lt;prefix&gt;. |
| cannot reserve temporary tables in WORK for out=&lt;out&gt; | check USER and existing &lt;prefix&gt; or _ADJOIN_ tables. |
| cannot read data=&lt;data set&gt; | check the libref and the member name. |
| out= names an input | write the result to a separate data set. |
| reserved prefix _sa_ in data=&lt;data set&gt; | give data= a new name for &lt;col&gt;. |
| cannot add &lt;value&gt; to data=&lt;data set&gt; | use a distinct name for each new column. |
| data=&lt;data set&gt; has no &lt;value&gt; | check the input column names. |
| wrong type for &lt;value&gt; in data=&lt;data set&gt; | use a %SCAN(character numeric, &lt;i&gt;) column. |

## See also

Build ADaM from SDTM: [%sdtm_inventory](sdtm_inventory.md), [%sdtm_supp](sdtm_supp.md), [%adam_adsl](adam_adsl.md), [%adam_ae](adam_ae.md), [%adam_bds](adam_bds.md), [%adam_change](adam_change.md), [%adam_visit](adam_visit.md), [%adam_check](adam_check.md), [%adam_compare](adam_compare.md).

## Proof

Synthetic cases with expected results, ran on SAS 9.4 M9, 13DEC2026.

The examples of this page ran on SAS 9.4 M9 on 2026-12-13, with a log free of ERROR and WARNING.

[How to read a check](../adam/quality.md) · [All definitions, examples and checks](https://datastep-studio.pages.dev/sapling-book/appendix/macros/)
