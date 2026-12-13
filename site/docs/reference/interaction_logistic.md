# %interaction_logistic

Returns the p-value of the treatment-by-subgroup interaction in a logistic regression of a response.

**Procedure:** PROC LOGISTIC · **Family:** [Subgroups](index.md#subgroups)

[Definition](https://github.com/datastep-labs/sapling-sas/blob/main/macros/interaction_logistic.sas) · [Lab example](https://github.com/datastep-labs/sapling-sas-lab/blob/main/macro-examples/interaction_logistic.sas) · [QC program](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/interaction_logistic.sas)

## Syntax

```sas
%interaction_logistic(
     data   =
   , where  =
   , var    =
   , event  = "Y"
   , by     =
   , factor =
   , covars =
   , class  =
   , stats  = pval="X.XXX"
   , label  =
   , out    =
   , debug  = no
 )
```

## Parameters

<a id="data"></a>`data=`
:   The input data set: one record per subject, with USUBJID. *(required)*

<a id="where"></a>`where=`
:   The records to use: a condition in parentheses, such as `where = (ittfl = 'Y')`. *(optional)*

<a id="var"></a>`var=`
:   The response: one variable, such as avalc. *(required)*

<a id="event"></a>`event=`
:   The value of the response that is the event: a text in quotes ("Y"). *(optional, default `"Y"`)*

<a id="by"></a>`by=`
:   The groups of the model, the treatment: one variable. *(required)*

<a id="factor"></a>`factor=`
:   The factor of the subgroups: one variable whose values are its levels (`factor = sex`). *(required)*

<a id="covars"></a>`covars=`
:   The numeric covariates of the model, separated by blanks (`covars = base`). *(optional)*

<a id="class"></a>`class=`
:   The other class factors of the model, separated by blanks (`class = sitegr1`). *(optional)*

<a id="stats"></a>`stats=`
:   The statistic with its pattern of the printed number: pval. *(optional, default `pval="X.XXX"`)*

<a id="label"></a>`label=`
:   The label of the block in the table: a text in quotes. A block is the rows of one call in the table. *(optional)*

<a id="out"></a>`out=`
:   The name of the result data set. *(required)*

<a id="debug"></a>`debug=`
:   yes: keep the work data sets _interaction_logistic_*. *(optional, default `no`)*
    Accepts: `yes`, `no`.

## Result

The data set of `out=`: the [result shape](../explanation/result-shape.md), one row for all groups and levels together: GROUPS (blank), BLOCK, STAT (pval), VALUE and TEXT.

## Details

Use [%interaction_glm](interaction_glm.md) for a continuous variable, [%interaction_genmod](interaction_genmod.md) for a count with its exposure, and [%interaction_phreg](interaction_phreg.md) for a time to an event. The macro fits two models with PROC LOGISTIC: the groups, the covariates, the class factors and the factor; and the same model with the treatment-by-factor terms. pval is the likelihood-ratio test: the difference of the likelihood-ratio chi-squares of the two fits, with the difference of their degrees of freedom. The models use one record per subject: a record with a missing response, group or level is not used.

## Examples

The examples run on the [example data](../tutorial/index.md#the-example-data) after `examples/setup.sas`. The output under each call is the output of that run. All examples of the reference run as one program: [examples/reference.sas](https://github.com/datastep-labs/sapling-sas/blob/main/examples/reference.sas).

<a id="ex-eos_int"></a>

Tests the treatment by sex interaction of discontinuation in a logistic model with age.

```sas
%interaction_logistic(
     data   = adsl
   , var    = eosstt
   , event  = "DISCONTINUED"
   , by     = trt01a
   , factor = sex
   , covars = age
   , label  = "Sex"
   , out    = eos_int
 )
```

```text
eos_int: 1 row
GROUPS  BLOCK  STAT         VALUE   TEXT
        Sex    pval  0.3541949314  0.354
```

## Messages

The macro gives only the [messages every macro shares](index.md#messages-every-macro-shares).

## See also

Subgroups: [%interaction_glm](interaction_glm.md), [%interaction_genmod](interaction_genmod.md), [%interaction_phreg](interaction_phreg.md).

## Proof

Checked against its known answer (on a small data set, the numbers worked out independently in R); ran on SAS 9.4 M9, 2026-11-12.

The known answers and test cases are kept with the development of the library, not in this repository.

The examples of this page ran on SAS 9.4 M9 on 2026-11-27, with a log free of ERROR and WARNING.

[How to read a check](../adam/quality.md) · [All definitions, examples and checks](https://datastep-studio.pages.dev/sapling-book/appendix/macros/)
