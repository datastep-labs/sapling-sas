# %interaction_glm

Returns the p-value of the treatment-by-subgroup interaction in a linear model of a continuous variable.

**Procedure:** PROC GLM · **Family:** [Subgroups](index.md#subgroups)

[Definition](https://github.com/datastep-labs/sapling-sas/blob/main/macros/interaction_glm.sas) · [Lab example](https://github.com/datastep-labs/sapling-sas-lab/blob/main/macro-examples/interaction_glm.sas) · [QC program](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/interaction_glm.sas)

## Syntax

```sas
%interaction_glm(
     data   =
   , where  =
   , var    =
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
:   The variable of the model: one numeric variable, such as chg. *(required)*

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
:   yes: keep the work data sets _interaction_glm_*. *(optional, default `no`)*
    Accepts: `yes`, `no`.

## Result

The data set of `out=`: the [result shape](../explanation/result-shape.md), one row for all groups and levels together: GROUPS (blank), BLOCK, STAT (pval), VALUE and TEXT.

## Details

Use [%interaction_logistic](interaction_logistic.md) for a response, [%interaction_genmod](interaction_genmod.md) for a count with its exposure, and [%interaction_phreg](interaction_phreg.md) for a time to an event. The model has the groups, the covariates, the class factors, the factor and the treatment-by-factor terms. pval is the Type III F test of the treatment-by-factor terms (PROC GLM). For this term of the highest order, the test is the same as the F test of the model with the terms against the model without them. The model uses one record per subject: a record with a missing value, group or level is not used.

## Examples

The examples run on the [example data](../tutorial/index.md#the-example-data) after `examples/setup.sas`. The output under each call is the output of that run. All examples of the reference run as one program: [examples/reference.sas](https://github.com/datastep-labs/sapling-sas/blob/main/examples/reference.sas).

<a id="ex-sbp_int"></a>

Tests the treatment by sex interaction of the change at Week 12, adjusted for baseline.

```sas
%interaction_glm(
     data   = advs
   , where  = (paramcd = 'SYSBP' AND avisit = 'Week 12' AND anl01fl = 'Y')
   , var    = chg
   , by     = trt01p
   , factor = sex
   , covars = base
   , label  = "Sex"
   , out    = sbp_int
 )
```

```text
sbp_int: 1 row
GROUPS  BLOCK  STAT         VALUE   TEXT
        Sex    pval  0.1755140868  0.176
```

## Messages

The macro gives only the [messages every macro shares](index.md#messages-every-macro-shares).

## See also

Subgroups: [%interaction_logistic](interaction_logistic.md), [%interaction_genmod](interaction_genmod.md), [%interaction_phreg](interaction_phreg.md).

## Proof

Checked against its known answer (on a small data set, the numbers worked out independently in R); ran on SAS 9.4 M9, 2026-11-12.

The known answers and test cases are kept with the development of the library, not in this repository.

The examples of this page ran on SAS 9.4 M9 on 2026-11-27, with a log free of ERROR and WARNING.

[How to read a check](../adam/quality.md) · [All definitions, examples and checks](https://datastep-studio.pages.dev/sapling-book/appendix/macros/)
