# %adam_ae

Builds a single period adverse event analysis data set from AE and ADSL.

**Procedure:** PROC SORT, DATA step, MERGE · **Family:** [Build ADaM from SDTM](index.md#sdtm)

[Definition](https://github.com/datastep-labs/sapling-sas/blob/main/macros/adam_ae.sas) · [Lab example](https://github.com/datastep-labs/sapling-sas-lab/blob/main/macro-examples/adam_ae.sas) · [QC program](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_ae.sas)

[Worked example](../adam/events.md) · [Run the pilot](../adam/workshop.md) · [Edit the metadata](../adam/metadata.md) · [Find a variable](../adam/variables.md)

## Syntax

```sas
%adam_ae(
     data  =
   , from  =
   , days  = none
   , out   =
   , debug = no
 )
```

## Parameters

<a id="data"></a>`data=`
:   AE with AESEQ, AESTDTC and AEENDTC. *(required)*

<a id="from"></a>`from=`
:   Single period ADSL with exposure dates. *(required)*

<a id="days"></a>`days=`
:   none or a nonnegative integer for the onset window after last exposure. *(optional, default `none`)*

<a id="out"></a>`out=`
:   A separate output data set. *(required)*

<a id="debug"></a>`debug=`
:   yes: keep the work data sets _adam_ae_*. *(optional, default `no`)*
    Accepts: `yes`, `no`.

## Result

The data set of `out=`: a data set with the original AE record, ASEQ, TRTP, TRTA, TRTSDT, TRTEDT, ASTDT, AENDT, ASTDY and AENDY. With `days=`, TRTEMFL is Y or N for evaluable onset, blank with TEUNKFL=Y for unknown dates.

## Details

Keeps AESEQ, the original terms and date text. By default no treatment emergent rule is assumed. The optional onset rule uses the inclusive interval from first exposure through the specified number of days after last exposure. It does not assess worsening or causality.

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
DATA ex_ae;
  studyid = 'DEMO';
  usubjid = '01';
  aeseq   = 7;
  aeterm  = 'Example event';
  aestdtc = '2024-04-04';
  aeendtc = '2024-04-05';
RUN;
```

<a id="ex-ex_events"></a>

Use the prespecified seven day follow up interval.

```sas
%adam_ae(
      data = work.ex_ae
    , from = work.ex_sl
    , days = 7
    , out  = ex_events
 )
```

```text
ex_events: 1 row
studyid  usubjid  aeseq  aeterm         aestdtc     aeendtc     trtp    trta    trtsdt  trtedt  aseq  astdt      aendt      astdy  aendy  trtemfl  teunkfl
DEMO          01      7  Example event  2024-04-04  2024-04-05  Active  Active   23436   23466     1  04APR2024  05APR2024     35     36  Y
```

## Messages

A wrong call writes the message and its fix to the log and stops. The macro also gives the [messages every macro shares](index.md#messages-every-macro-shares).

| Message | Fix |
|---|---|
| invalid days=&lt;days&gt; | give days=none or an integer from 0 to 99999. |
| invalid data= event or subject record | check unique keys, matching subjects and date order. |
| invalid or reserved out=&lt;out&gt; | use a distinct SAS member name outside &lt;prefix&gt;. |
| cannot reserve temporary tables in WORK for out=&lt;out&gt; | check USER and existing &lt;prefix&gt; or _ADJOIN_ tables. |
| cannot read data=&lt;data set&gt; | check the libref and the member name. |
| out= names an input | write the result to a separate data set. |
| reserved prefix _sa_ in data=&lt;data set&gt; | give data= a new name for &lt;col&gt;. |
| cannot add &lt;value&gt; to data=&lt;data set&gt; | use a distinct name for each new column. |
| data=&lt;data set&gt; has no &lt;value&gt; | check the input column names. |
| wrong type for &lt;value&gt; in data=&lt;data set&gt; | use a %SCAN(character numeric, &lt;i&gt;) column. |

## See also

Build ADaM from SDTM: [%sdtm_inventory](sdtm_inventory.md), [%sdtm_supp](sdtm_supp.md), [%adam_date](adam_date.md), [%adam_adsl](adam_adsl.md), [%adam_bds](adam_bds.md), [%adam_change](adam_change.md), [%adam_visit](adam_visit.md), [%adam_check](adam_check.md), [%adam_compare](adam_compare.md).

## Proof

Synthetic cases with expected results, ran on SAS 9.4 M9, 13DEC2026.

The examples of this page ran on SAS 9.4 M9 on 2026-12-13, with a log free of ERROR and WARNING.

[How to read a check](../adam/quality.md) · [All definitions, examples and checks](https://datastep-studio.pages.dev/sapling-book/appendix/macros/)
