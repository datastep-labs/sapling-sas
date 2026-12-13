# %adam_compare

Compares specified columns of two independent data sets by a complete unique key.

**Procedure:** PROC SORT, DATA step, MERGE · **Family:** [Build ADaM from SDTM](index.md#sdtm)

[Definition](https://github.com/datastep-labs/sapling-sas/blob/main/macros/adam_compare.sas) · [Lab example](https://github.com/datastep-labs/sapling-sas-lab/blob/main/macro-examples/adam_compare.sas) · [QC program](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_compare.sas)

[Worked example](../adam/quality.md) · [Run the pilot](../adam/workshop.md) · [Edit the metadata](../adam/metadata.md) · [Find a variable](../adam/variables.md)

## Syntax

```sas
%adam_compare(
     data  =
   , from  =
   , by    =
   , vars  =
   , tol   = 0
   , out   =
   , debug = no
 )
```

## Parameters

<a id="data"></a>`data=`
:   Production data set. *(required)*

<a id="from"></a>`from=`
:   Independently programmed reference data set. *(required)*

<a id="by"></a>`by=`
:   Complete keys in matching order, separated by blanks. *(required)*

<a id="vars"></a>`vars=`
:   Analysis variables to check, excluding the keys. *(required)*

<a id="tol"></a>`tol=`
:   Absolute numeric tolerance, zero means exact. *(optional, default `0`)*

<a id="out"></a>`out=`
:   A separate output data set. *(required)*

<a id="debug"></a>`debug=`
:   yes: keep the work data sets _adam_compare_*. *(optional, default `no`)*
    Accepts: `yes`, `no`.

## Result

The data set of `out=`: a data set with the key, NPROD, NREF, QCSTATUS and QCISSUE. A value mismatch gives one row per differing variable with QCVAR, QCPROD and QCREF. Use only a newly completed result. Any FAIL requires investigation.

## Details

Returns a result for each key, including missing or duplicate keys and records present on just one side. Numeric values use an absolute tolerance. Character and special missing values compare exactly under SAS equality. Two empty inputs fail.

## Examples

The examples run on the [example data](../tutorial/index.md#the-example-data) after `examples/setup.sas`. The output under each call is the output of that run. All examples of the reference run as one program: [examples/reference.sas](https://github.com/datastep-labs/sapling-sas/blob/main/examples/reference.sas).

```sas
DATA ex_prod;
  usubjid = '01';
  count   = 3;
  OUTPUT;
  usubjid = '02';
  count   = 6;
  OUTPUT;
RUN;
```

```sas
DATA ex_ref;
  usubjid = '01';
  count   = 4;
RUN;
```

<a id="ex-ex_diffs"></a>

Identify the changed count and the missing second subject.

```sas
%adam_compare(
      data = work.ex_prod
    , from = work.ex_ref
    , by   = usubjid
    , vars = count
    , out  = ex_diffs
 )
```

```text
ex_diffs: 2 rows
qcstatus  qcissue          qcvar  qcprod  qcref  usubjid  nprod  nref
FAIL      VALUE            COUNT       3      4       01      1     1
FAIL      PRODUCTION_ONLY                             02      1     0
```

## Messages

A wrong call writes the message and its fix to the log and stops. The macro also gives the [messages every macro shares](index.md#messages-every-macro-shares).

| Message | Fix |
|---|---|
| incompatible by=, vars= or tol= | use distinct names, like types and nonnegative tol=. |
| invalid or reserved out=&lt;out&gt; | use a distinct SAS member name outside &lt;prefix&gt;. |
| cannot reserve temporary tables in WORK for out=&lt;out&gt; | check USER and existing &lt;prefix&gt; or _ADJOIN_ tables. |
| cannot read data=&lt;data set&gt; | check the libref and the member name. |
| out= names an input | write the result to a separate data set. |
| reserved prefix _sa_ in data=&lt;data set&gt; | give data= a new name for &lt;col&gt;. |
| cannot add &lt;value&gt; to data=&lt;data set&gt; | use a distinct name for each new column. |
| data=&lt;data set&gt; has no &lt;value&gt; | check the input column names. |
| wrong type for &lt;value&gt; in data=&lt;data set&gt; | use a %SCAN(character numeric, &lt;i&gt;) column. |

## See also

Build ADaM from SDTM: [%sdtm_inventory](sdtm_inventory.md), [%sdtm_supp](sdtm_supp.md), [%adam_date](adam_date.md), [%adam_adsl](adam_adsl.md), [%adam_ae](adam_ae.md), [%adam_bds](adam_bds.md), [%adam_change](adam_change.md), [%adam_visit](adam_visit.md), [%adam_check](adam_check.md).

## Proof

Synthetic cases with expected results, ran on SAS 9.4 M9, 13DEC2026.

The examples of this page ran on SAS 9.4 M9 on 2026-12-13, with a log free of ERROR and WARNING.

[How to read a check](../adam/quality.md) · [All definitions, examples and checks](https://datastep-studio.pages.dev/sapling-book/appendix/macros/)
