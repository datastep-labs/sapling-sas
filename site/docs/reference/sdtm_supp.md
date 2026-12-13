# %sdtm_supp

Adds selected character qualifiers from a SUPP domain by study and subject, with an optional numeric parent sequence.

**Procedure:** PROC SORT, DATA step, MERGE · **Family:** [Build ADaM from SDTM](index.md#sdtm)

[Definition](https://github.com/datastep-labs/sapling-sas/blob/main/macros/sdtm_supp.sas) · [Lab example](https://github.com/datastep-labs/sapling-sas-lab/blob/main/macro-examples/sdtm_supp.sas) · [QC program](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/sdtm_supp.sas)

[Worked example](../adam/subjects.md) · [Run the pilot](../adam/workshop.md) · [Edit the metadata](../adam/metadata.md) · [Find a variable](../adam/variables.md)

## Syntax

```sas
%sdtm_supp(
     data   =
   , from   =
   , domain =
   , idvar  =
   , qnam   =
   , out    =
   , debug  = no
 )
```

## Parameters

<a id="data"></a>`data=`
:   Parent domain such as DM or AE. *(required)*

<a id="from"></a>`from=`
:   SUPP data with RDOMAIN, IDVAR, IDVARVAL, QNAM and QVAL. *(required)*

<a id="domain"></a>`domain=`
:   Parent domain code in RDOMAIN. *(required)*

<a id="idvar"></a>`idvar=`
:   Parent sequence such as aeseq or omit for DM. *(optional)*

<a id="qnam"></a>`qnam=`
:   Space separated QNAM values, each a new column. *(required)*

<a id="out"></a>`out=`
:   A separate output data set. *(required)*

<a id="debug"></a>`debug=`
:   yes: keep the work data sets _sdtm_supp_*. *(optional, default `no`)*
    Accepts: `yes`, `no`.

## Result

The data set of `out=`: the parent data set in its original order, plus one character column per requested QNAM. The original parent and supplemental data remain intact.

## Details

Requires one parent per key. A missing qualifier stays blank. Duplicate or orphan values and name collisions stop the call.

## Examples

The examples run on the [example data](../tutorial/index.md#the-example-data) after `examples/setup.sas`. The output under each call is the output of that run. All examples of the reference run as one program: [examples/reference.sas](https://github.com/datastep-labs/sapling-sas/blob/main/examples/reference.sas).

```sas
DATA ex_ae;
  studyid = 'DEMO';
  usubjid = '01';
  aeseq   = 7;
RUN;
```

```sas
DATA ex_supp;
  studyid  = 'DEMO';
  usubjid  = '01';
  rdomain  = 'AE';
  idvar    = 'AESEQ';
  idvarval = '7';
  qnam     = 'REVIEW';
  qval     = 'Y';
RUN;
```

<a id="ex-ex_updated"></a>

Add a supplemental qualifier to its parent event.

```sas
%sdtm_supp(
      data   = work.ex_ae
    , from   = work.ex_supp
    , domain = AE
    , idvar  = aeseq
    , qnam   = review
    , out    = ex_updated
 )
```

```text
ex_updated: 1 row
studyid  usubjid  aeseq  review
DEMO          01      7  Y
```

## Messages

A wrong call writes the message and its fix to the log and stops. The macro also gives the [messages every macro shares](index.md#messages-every-macro-shares).

| Message | Fix |
|---|---|
| invalid domain=&lt;domain&gt; | give domain= a two letter code. |
| duplicate, invalid or unmatched key or value in from= | check IDVAR, IDVARVAL and one value per parent and QNAM. |
| invalid or reserved out=&lt;out&gt; | use a distinct SAS member name outside &lt;prefix&gt;. |
| cannot reserve temporary tables in WORK for out=&lt;out&gt; | check USER and existing &lt;prefix&gt; or _ADJOIN_ tables. |
| cannot read data=&lt;data set&gt; | check the libref and the member name. |
| out= names an input | write the result to a separate data set. |
| reserved prefix _sa_ in data=&lt;data set&gt; | give data= a new name for &lt;col&gt;. |
| cannot add &lt;value&gt; to data=&lt;data set&gt; | use a distinct name for each new column. |
| data=&lt;data set&gt; has no &lt;value&gt; | check the input column names. |
| wrong type for &lt;value&gt; in data=&lt;data set&gt; | use a %SCAN(character numeric, &lt;i&gt;) column. |

## See also

Build ADaM from SDTM: [%sdtm_inventory](sdtm_inventory.md), [%adam_date](adam_date.md), [%adam_adsl](adam_adsl.md), [%adam_ae](adam_ae.md), [%adam_bds](adam_bds.md), [%adam_change](adam_change.md), [%adam_visit](adam_visit.md), [%adam_check](adam_check.md), [%adam_compare](adam_compare.md).

## Proof

Synthetic cases with expected results, ran on SAS 9.4 M9, 13DEC2026.

The examples of this page ran on SAS 9.4 M9 on 2026-12-13, with a log free of ERROR and WARNING.

[How to read a check](../adam/quality.md) · [All definitions, examples and checks](https://datastep-studio.pages.dev/sapling-book/appendix/macros/)
