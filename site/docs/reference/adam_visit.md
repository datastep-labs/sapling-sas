# %adam_visit

Maps analysis days to disjoint inclusive windows supplied by the caller.

**Procedure:** PROC SORT, DATA step, MERGE · **Family:** [Build ADaM from SDTM](index.md#sdtm)

[Definition](https://github.com/datastep-labs/sapling-sas/blob/main/macros/adam_visit.sas) · [Lab example](https://github.com/datastep-labs/sapling-sas-lab/blob/main/macro-examples/adam_visit.sas) · [QC program](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_visit.sas)

[Worked example](../adam/findings.md) · [Run the pilot](../adam/workshop.md) · [Edit the metadata](../adam/metadata.md) · [Find a variable](../adam/variables.md)

## Syntax

```sas
%adam_visit(
     data  =
   , from  =
   , where =
   , by    = studyid usubjid paramcd
   , seq   = aseq
   , tie   =
   , out   =
   , debug = no
 )
```

## Parameters

<a id="data"></a>`data=`
:   BDS records with ADY. *(required)*

<a id="from"></a>`from=`
:   Windows with AVISIT, AVISITN, AWLO, AWHI and AWTARGET. *(required)*

<a id="where"></a>`where=`
:   Condition identifying eligible analysis records. *(required)*

<a id="by"></a>`by=`
:   Group columns, including any analysis strata. *(optional, default `studyid usubjid paramcd`)*

<a id="seq"></a>`seq=`
:   Numeric sequence used to break same day ties. *(optional, default `aseq`)*

<a id="tie"></a>`tie=`
:   earlier or later for equidistant days. *(required)*
    Accepts: `earlier`, `later`.

<a id="out"></a>`out=`
:   A separate output data set. *(required)*

<a id="debug"></a>`debug=`
:   yes: keep the work data sets _adam_visit_*. *(optional, default `no`)*
    Accepts: `yes`, `no`.

## Result

The data set of `out=`: a data set in source order with AVISIT, AVISITN, AWRANGE, AWLO, AWHI, AWTARGET, AWTDIFF, AWU and ANL01FL. Out of window days have no assigned visit.

## Details

Marks one eligible record closest to target per group and window. The caller chooses earlier or later for equidistant days. Within one day the smaller sequence wins. Days -1 and 1 are one day apart. Retains every input record.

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

```sas
DATA ex_windows;
  avisit   = 'Week 1';
  avisitn  = 1;
  awlo     = 6;
  awhi     = 10;
  awtarget = 8;
RUN;
```

<a id="ex-ex_visits"></a>

Resolve a tie between Days 7 and 9 in favour of Day 9.

```sas
%adam_visit(
      data  = work.ex_measures
    , from  = work.ex_windows
    , where = (NOT MISSING(aval))
    , tie   = later
    , out   = ex_visits
 )
```

```text
ex_visits: 3 rows
anl01fl  awrange       awu   studyid  usubjid  paramcd  aseq  ady    adt  aval  avisit  avisitn  awlo  awhi  awtarget  awtdiff
                             DEMO          01  SBP         1   -1  23435   120
         6 to 10 DAYS  DAYS  DEMO          01  SBP         2    7  23442   132  Week 1        1     6    10         8        1
Y        6 to 10 DAYS  DAYS  DEMO          01  SBP         3    9  23444   117  Week 1        1     6    10         8        1
```

## Messages

A wrong call writes the message and its fix to the log and stops. The macro also gives the [messages every macro shares](index.md#messages-every-macro-shares).

| Message | Fix |
|---|---|
| invalid or overlapping windows in from= | give unique visits with a target inside each range. |
| bad key or invalid day in data= | check by= and seq= and exclude day zero. |
| invalid or reserved out=&lt;out&gt; | use a distinct SAS member name outside &lt;prefix&gt;. |
| cannot reserve temporary tables in WORK for out=&lt;out&gt; | check USER and existing &lt;prefix&gt; or _ADJOIN_ tables. |
| cannot read data=&lt;data set&gt; | check the libref and the member name. |
| out= names an input | write the result to a separate data set. |
| reserved prefix _sa_ in data=&lt;data set&gt; | give data= a new name for &lt;col&gt;. |
| cannot add &lt;value&gt; to data=&lt;data set&gt; | use a distinct name for each new column. |
| data=&lt;data set&gt; has no &lt;value&gt; | check the input column names. |
| wrong type for &lt;value&gt; in data=&lt;data set&gt; | use a %SCAN(character numeric, &lt;i&gt;) column. |

## See also

Build ADaM from SDTM: [%sdtm_inventory](sdtm_inventory.md), [%sdtm_supp](sdtm_supp.md), [%adam_date](adam_date.md), [%adam_adsl](adam_adsl.md), [%adam_ae](adam_ae.md), [%adam_bds](adam_bds.md), [%adam_change](adam_change.md), [%adam_check](adam_check.md), [%adam_compare](adam_compare.md).

## Proof

Synthetic cases with expected results, ran on SAS 9.4 M9, 13DEC2026.

The examples of this page ran on SAS 9.4 M9 on 2026-12-13, with a log free of ERROR and WARNING.

[How to read a check](../adam/quality.md) · [All definitions, examples and checks](https://datastep-studio.pages.dev/sapling-book/appendix/macros/)
