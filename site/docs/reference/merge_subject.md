# %merge_subject

Copies variables from a data set with one row per subject to every row of that subject, matched by USUBJID.

**Procedure:** PROC SORT, MERGE · **Family:** [ADaM steps](index.md#adam)

[Definition](https://github.com/datastep-labs/sapling-sas/blob/main/macros/merge_subject.sas) · [Lab example](https://github.com/datastep-labs/sapling-sas-lab/blob/main/macro-examples/merge_subject.sas) · [QC program](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/merge_subject.sas)

## Syntax

```sas
%merge_subject(
     data  =
   , from  =
   , vars  =
   , debug = no
 )
```

## Parameters

<a id="data"></a>`data=`
:   The data set to change in place, such as adsl or adae. *(required)*

<a id="from"></a>`from=`
:   The data set to copy from: one row per subject, with USUBJID. *(required)*

<a id="vars"></a>`vars=`
:   The variables to copy, separated by blanks. new=old copies the variable old under the name new (`vars = trtsdt trt01a=arm`). *(required)*

<a id="debug"></a>`debug=`
:   yes: keep the work data sets _merge_subject_*. *(optional, default `no`)*
    Accepts: `yes`, `no`.

## Result

The data sets: `data=`, changed in place: the variables of `vars=` added to every row, with the values of the subject in `from=`. A subject not in `from=` gets missing values.

## Details

Use [%pick](pick.md) when the other data set has more rows per subject and one of them gives the value. The rows of `data=` keep their order. A subject that `from=` does not have gets missing values. The macro stops with an ERROR when `from=` has two rows of one subject, or when a variable of `vars=` is not in `from=`.

## Examples

The examples run on the [example data](../tutorial/index.md#the-example-data) after `examples/setup.sas`. The output under each call is the output of that run. All examples of the reference run as one program: [examples/reference.sas](https://github.com/datastep-labs/sapling-sas/blob/main/examples/reference.sas).

Copies the time to event records with four variables of their own.

```sas
DATA tt;
  SET adtte;
  KEEP usubjid paramcd aval cnsr;
RUN;
```

Adds the age group, the race and the planned treatment of adsl by USUBJID, two of them renamed.

```sas
%merge_subject(
     data = tt
   , from = adsl
   , vars = agegr1 race trtp=trt01p trtpn=trt01pn
 )
```

```text
tt: the first 15 of 512 rows
USUBJID      PARAMCD  AVAL  CNSR  AGEGR1  RACE   TRTP                  TRTPN
01-701-1015  OS        182     1  18-64   WHITE  Placebo                   0
01-701-1015  PFS        64     1  18-64   WHITE  Placebo                   0
01-701-1015  RSD         1     1  18-64   WHITE  Placebo                   0
01-701-1023  OS         29     1  18-64   WHITE  Placebo                   0
01-701-1023  PFS         1     1  18-64   WHITE  Placebo                   0
01-701-1028  OS        180     1  >64     WHITE  Xanomeline High Dose     81
01-701-1028  PFS        43     0  >64     WHITE  Xanomeline High Dose     81
01-701-1033  OS         28     1  >64     WHITE  Xanomeline Low Dose      54
01-701-1033  PFS         1     1  >64     WHITE  Xanomeline Low Dose      54
01-701-1034  OS        183     1  >64     WHITE  Xanomeline High Dose     81
01-701-1034  PFS        43     1  >64     WHITE  Xanomeline High Dose     81
01-701-1047  OS         55     1  >64     WHITE  Placebo                   0
01-701-1047  PFS         1     1  >64     WHITE  Placebo                   0
01-701-1097  OS        190     1  >64     WHITE  Xanomeline Low Dose      54
01-701-1097  PFS        22     1  >64     WHITE  Xanomeline Low Dose      54
```

## Messages

A wrong call writes the message and its fix to the log and stops. The macro also gives the [messages every macro shares](index.md#messages-every-macro-shares).

| Message | Fix |
|---|---|
| vars=&lt;bad&gt; is not a variable of &lt;fromds&gt; | give vars= variables of from= (new=old to rename one). |
| from=&lt;from&gt; has more than one row of a subject (&lt;twice&gt;). | give from= one row per subject, or use pick.sas. |

## See also

ADaM steps: [%pick](pick.md), [%summarize](summarize.md), [%summarize_groups](summarize_groups.md), [%baseline](baseline.md), [%flag_first](flag_first.md), [%flag_if_any](flag_if_any.md), [%windows](windows.md), [%visits](visits.md), [%locf](locf.md), [%relchange](relchange.md), [%param_wide](param_wide.md), [%pool](pool.md), [%tte](tte.md).

## Proof

Checked on its test cases of the variables copied from the subjects and from a period (small made-up records): every value the same as that of the expected records; ran on SAS 9.4 M9, 2026-11-12.

The known answers and test cases are kept with the development of the library, not in this repository.

The examples of this page ran on SAS 9.4 M9 on 2026-11-27, with a log free of ERROR and WARNING.

[How to read a check](../adam/quality.md) · [All definitions, examples and checks](https://datastep-studio.pages.dev/sapling-book/appendix/macros/)
