# %adam_change

Selects the latest eligible nonmissing baseline per group.

**Procedure:** PROC SORT, DATA step, MERGE · **Family:** [Build ADaM from SDTM](index.md#sdtm)

[Definition](https://github.com/datastep-labs/sapling-sas/blob/main/macros/adam_change.sas) · [Lab example](https://github.com/datastep-labs/sapling-sas-lab/blob/main/macro-examples/adam_change.sas) · [QC program](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_change.sas)

[Worked example](../adam/findings.md) · [Run the pilot](../adam/workshop.md) · [Edit the metadata](../adam/metadata.md) · [Find a variable](../adam/variables.md)

## Syntax

```sas
%adam_change(
     data  =
   , where =
   , by    = studyid usubjid paramcd
   , date  = adt
   , seq   = aseq
   , post  =
   , out   =
   , debug = no
 )
```

## Parameters

<a id="data"></a>`data=`
:   Observed numeric BDS data with AVAL. *(required)*

<a id="where"></a>`where=`
:   Condition identifying eligible baseline records. *(required)*

<a id="by"></a>`by=`
:   Grouping keys, including any period and baseline type. *(optional, default `studyid usubjid paramcd`)*

<a id="date"></a>`date=`
:   Numeric order variable such as adt or adtm. *(optional, default `adt`)*

<a id="seq"></a>`seq=`
:   Numeric sequence breaking ties on the same date. *(optional, default `aseq`)*

<a id="post"></a>`post=`
:   Condition specifying the rows for change. *(required)*

<a id="out"></a>`out=`
:   A separate output data set. *(required)*

<a id="debug"></a>`debug=`
:   yes: keep the work data sets _adam_change_*. *(optional, default `no`)*
    Accepts: `yes`, `no`.

## Result

The data set of `out=`: a data set in the original order with ABLFL, BASE, CHG and PCHG. Without a baseline these variables remain missing. Group by BASETYPE as well when the study has multiple baseline definitions.

## Details

A tie uses the highest sequence. The caller defines baseline and change eligibility separately. Carries the observed baseline to every record and derives change on eligible nonbaseline rows. Does not divide by zero.

## Examples

The examples run on the [example data](../tutorial/index.md#the-example-data) after `examples/setup.sas`. The output under each call is the output of that run. All examples of the reference run as one program: [examples/reference.sas](https://github.com/datastep-labs/sapling-sas/blob/main/examples/reference.sas).

```sas
DATA ex_measures;
  studyid = 'DEMO';
  usubjid = '01';
  paramcd = 'SBP';
  DO aseq = 1 TO 3;
    ady  = CHOOSEN(aseq, -1, 7, 9);
    adt  = CHOOSEN(aseq, '29FEB2024'D, '07MAR2024'D, '09MAR2024'D);
    aval = CHOOSEN(aseq, 120, 132, 117);
    OUTPUT;
  END;
RUN;
```

<a id="ex-ex_change"></a>

Use the last pre-treatment result for post-treatment changes.

```sas
%adam_change(
      data  = work.ex_measures
    , where = (NOT MISSING(ady) AND ady < 0)
    , post  = (ady > 0)
    , out   = ex_change
 )
```

```text
ex_change: 3 rows
ablfl  studyid  usubjid  paramcd  aseq  ady    adt  aval  base  chg  pchg
Y      DEMO          01  SBP         1   -1  23435   120   120
       DEMO          01  SBP         2    7  23442   132   120   12    10
       DEMO          01  SBP         3    9  23444   117   120   -3  -2.5
```

## Messages

A wrong call writes the message and its fix to the log and stops. The macro also gives the [messages every macro shares](index.md#messages-every-macro-shares).

| Message | Fix |
|---|---|
| missing group or ambiguous order in data= | give by= complete keys and seq= a unique tie breaker. |
| invalid or reserved out=&lt;out&gt; | use a distinct SAS member name outside &lt;prefix&gt;. |
| cannot reserve temporary tables in WORK for out=&lt;out&gt; | check USER and existing &lt;prefix&gt; or _ADJOIN_ tables. |
| cannot read data=&lt;data set&gt; | check the libref and the member name. |
| out= names an input | write the result to a separate data set. |
| reserved prefix _sa_ in data=&lt;data set&gt; | give data= a new name for &lt;col&gt;. |
| cannot add &lt;value&gt; to data=&lt;data set&gt; | use a distinct name for each new column. |
| data=&lt;data set&gt; has no &lt;value&gt; | check the input column names. |
| wrong type for &lt;value&gt; in data=&lt;data set&gt; | use a %SCAN(character numeric, &lt;i&gt;) column. |

## See also

Build ADaM from SDTM: [%sdtm_inventory](sdtm_inventory.md), [%sdtm_supp](sdtm_supp.md), [%adam_date](adam_date.md), [%adam_adsl](adam_adsl.md), [%adam_ae](adam_ae.md), [%adam_bds](adam_bds.md), [%adam_visit](adam_visit.md), [%adam_check](adam_check.md), [%adam_compare](adam_compare.md).

## Proof

Synthetic cases with expected results, ran on SAS 9.4 M9, 13DEC2026.

The examples of this page ran on SAS 9.4 M9 on 2026-12-13, with a log free of ERROR and WARNING.

[How to read a check](../adam/quality.md) · [All definitions, examples and checks](https://datastep-studio.pages.dev/sapling-book/appendix/macros/)
