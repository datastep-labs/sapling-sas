# Find a variable

Start with a column in an analysis dataset. Find its inputs, locate the decision that controls it, and try a check that could expose a mistake. The choices below belong to the **single-period CDISCPILOT01 exercise**. Use your own approved specifications when adapting the rules.

[Download the variable map](variables.csv) · [Open the rule sheet](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/window-30/study.adam-plan.json) · [Learn how to edit it](metadata.md)

<div class="field-search" hidden>
<label for="field-query">Search by output, input or decision</label>
<div><input id="field-query" type="search" autocapitalize="off" autocomplete="off" placeholder="Try TRTEMFL, VSSTRESN or baseline"><button type="button" class="field-clear">Clear</button></div>
<div class="field-shortcuts"><button type="button">ADSL</button><button type="button">ADAE</button><button type="button">ADVS</button><button type="button">ADLB</button><button type="button">ANL01FL</button><button type="button">Checks</button></div>
<div class="field-status" role="status" aria-live="polite"></div></div>

<section class="field-entry" markdown="1">

**ADSL**

## STUDYID · USUBJID {#adam-adsl-studyid}

**From** DM.STUDYID, DM.USUBJID<br>
**Decision** `study`

Use the pair from DM as the subject key. Each subject must be present once, including those without qualifying exposure.

**Check it.** Compare the two sets of keys in both directions. Check for duplicate or blank identifiers before counting rows.

[%adam_adsl](../reference/adam_adsl.md) · [Worked example](subjects.md) · [SAS definition](https://github.com/datastep-labs/sapling-sas/blob/main/macros/adam_adsl.sas) · [Teaching check](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_adsl.sas)

</section>

<section class="field-entry" markdown="1">

**ADSL**

## TRT01P · TRT01A {#adam-adsl-trt01p}

**From** DM.ARM, DM.ACTARM<br>
**Decision** `exposure.planned`, `exposure.actual`

Copy the planned arm and the actual arm separately. Keep every DM subject.

**Check it.** Find a subject with different assignments. Check each label against its own source. Count one record for each of the 306 DM keys.

[%adam_adsl](../reference/adam_adsl.md) · [Worked example](subjects.md) · [SAS definition](https://github.com/datastep-labs/sapling-sas/blob/main/macros/adam_adsl.sas) · [Teaching check](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_adsl.sas)

</section>

<section class="field-entry" markdown="1">

**ADSL**

## TRTSDT · FEXSEQ {#adam-adsl-trtsdt}

**From** EX.EXDOSE, EX.EXTRT, EX.EXSTDTC, EX.EXSEQ<br>
**Decision** `exposure.doses`, `exposure.zeroDoseTreatments`

Take the earliest eligible start. For equal start dates keep the smallest sequence. The pilot allows positive doses and a zero dose of PLACEBO.

**Check it.** Rebuild the eligible EX records for one subject. Use FEXSEQ to find the start. Verify that every earlier record was ineligible.

[%adam_adsl](../reference/adam_adsl.md) · [Worked example](subjects.md) · [SAS definition](https://github.com/datastep-labs/sapling-sas/blob/main/macros/adam_adsl.sas) · [Teaching check](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_adsl.sas)

</section>

<section class="field-entry" markdown="1">

**ADSL**

## TRTEDT · LEXSEQ · TRTEDTF {#adam-adsl-trtedt}

**From** EX.EXENDTC, EX.EXSTDTC, EX.EXSEQ, dose eligibility<br>
**Decision** `exposure.endRule`

For a blank end use that exposure’s start in this example. Select the latest end, then the largest sequence. TRTEDTF is Y if that selected end was imputed.

**Check it.** Join LEXSEQ back to EX by study and subject. Six selected ends used the start date. A missing end on an earlier unselected row is insufficient.

[%adam_adsl](../reference/adam_adsl.md) · [Worked example](subjects.md) · [SAS definition](https://github.com/datastep-labs/sapling-sas/blob/main/macros/adam_adsl.sas) · [Teaching check](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_adsl.sas)

</section>

<section class="field-entry" markdown="1">

**ADSL**

## SAFFL {#adam-adsl-saffl}

**From** DM subject key, eligible EX rows<br>
**Decision** `exposure.safety`, `exposure.doses`

Set Y when the subject has a qualifying exposure and N otherwise. A zero dose is not enough on its own.

**Check it.** Count distinct exposed subjects from EX. Expect 254 Y and 52 N. Check that the unexposed DM subjects still have rows.

[%adam_adsl](../reference/adam_adsl.md) · [Worked example](subjects.md) · [SAS definition](https://github.com/datastep-labs/sapling-sas/blob/main/macros/adam_adsl.sas) · [Teaching check](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_adsl.sas)

</section>

<section class="field-entry" markdown="1">

**ADAE**

## STUDYID · USUBJID · AESEQ {#adam-ae-studyid}

**From** AE.STUDYID, AE.USUBJID, AE.AESEQ<br>
**Decision** `study`

Keep the source event identifier with its subject. Every AE record must resolve to one ADSL subject.

**Check it.** Confirm one row per source event key and compare both key sets. All three follow-up rules retain exactly the same event keys.

[%adam_ae](../reference/adam_ae.md) · [Worked example](events.md) · [SAS definition](https://github.com/datastep-labs/sapling-sas/blob/main/macros/adam_ae.sas) · [Teaching check](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_ae.sas)

</section>

<section class="field-entry" markdown="1">

**ADAE**

## ASEQ {#adam-ae-aseq}

**From** AE.AESEQ, STUDYID, USUBJID<br>
**Decision** `Fixed ordering`

Number rows within the subject in source sequence order. Retain the original AESEQ even if the source sequence has gaps.

**Check it.** Compare event keys with AE. For a stable source comparison use STUDYID, USUBJID and AESEQ. Gaps can make ASEQ differ from AESEQ.

[%adam_ae](../reference/adam_ae.md) · [Worked example](events.md) · [SAS definition](https://github.com/datastep-labs/sapling-sas/blob/main/macros/adam_ae.sas) · [Teaching check](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_ae.sas)

</section>

<section class="field-entry" markdown="1">

**ADAE**

## TRTP · TRTA · TRTSDT · TRTEDT {#adam-ae-trtp}

**From** ADSL.TRT01P, ADSL.TRT01A, ADSL.TRTSDT, ADSL.TRTEDT<br>
**Decision** `exposure`

Attach the corresponding subject’s assignments and exposure dates by STUDYID and USUBJID for one period.

**Check it.** Check one treated and one unexposed subject against ADSL. A missing subject match requires investigation.

[%adam_ae](../reference/adam_ae.md) · [Worked example](events.md) · [SAS definition](https://github.com/datastep-labs/sapling-sas/blob/main/macros/adam_ae.sas) · [Teaching check](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_ae.sas)

</section>

<section class="field-entry" markdown="1">

**ADAE**

## ASTDT · AENDT · ASTDY · AENDY {#adam-ae-astdt}

**From** AE.AESTDTC, AE.AEENDTC, ADSL.TRTSDT<br>
**Decision** `Fixed date handling`

Use the local date of a complete date or timestamp. For each endpoint, subtract treatment start and add one on or after that date. Partial dates stay missing.

**Check it.** Compare the day before first dose and the first dose date. Expect −1 and 1. An event with a missing end can still have an evaluable onset.

[%adam_ae](../reference/adam_ae.md) · [Worked example](events.md) · [SAS definition](https://github.com/datastep-labs/sapling-sas/blob/main/macros/adam_ae.sas) · [Teaching check](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_ae.sas)

</section>

<section class="field-entry" markdown="1">

**ADAE**

## TRTEMFL · TEUNKFL {#adam-ae-trtemfl}

**From** AE.AESTDTC, ADSL.TRTSDT, ADSL.TRTEDT<br>
**Decision** `adverseEvents.mode`, `adverseEvents.days`

With onset timing enabled, count from first dose through last dose plus the chosen days, inclusive. Use N outside it. If any required date is missing leave TRTEMFL blank and set TEUNKFL to Y. This exercise has no worsening rule.

**Check it.** At seven days check the last included date and the next date. Expect Y then N. Reconcile 1,112 Y, 53 N and 26 unknowns against all 1,191 events.

[%adam_ae](../reference/adam_ae.md) · [Worked example](events.md) · [SAS definition](https://github.com/datastep-labs/sapling-sas/blob/main/macros/adam_ae.sas) · [Teaching check](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_ae.sas)

</section>

<section class="field-entry" markdown="1">

**ADVS · ADLB**

## STUDYID · USUBJID {#adam-bds-studyid}

**From** STUDYID and USUBJID in VS or LB<br>
**Decision** `study`, `findings[].domain`

Carry both identifiers from the selected finding. Resolve its treatment and reference dates against a single subject record.

**Check it.** Group by the subject pair and compare record counts against the selected source. Include SRCSEQ when matching observations.

[%adam_bds](../reference/adam_bds.md) · [Worked example](findings.md) · [SAS definition](https://github.com/datastep-labs/sapling-sas/blob/main/macros/adam_bds.sas) · [Teaching check](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_bds.sas)

</section>

<section class="field-entry" markdown="1">

**ADVS · ADLB**

## SRCDOM · SRCVAR · SRCSEQ · ASEQ {#adam-bds-srcdom}

**From** VS.VSSEQ or LB.LBSEQ, source domain and result column<br>
**Decision** `findings[].domain`, `findings[].kind`

Retain the source domain, value column and original sequence. Assign ASEQ in source sequence order within subject after filtering.

**Check it.** Join by study, subject and SRCSEQ to the indicated domain. A filtered source sequence need not equal the output row number.

[%adam_bds](../reference/adam_bds.md) · [Worked example](findings.md) · [SAS definition](https://github.com/datastep-labs/sapling-sas/blob/main/macros/adam_bds.sas) · [Teaching check](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_bds.sas)

</section>

<section class="field-entry" markdown="1">

**ADVS · ADLB**

## TRTP · TRTA · TRTSDT · TRTEDT {#adam-bds-trtp}

**From** ADSL.TRT01P, ADSL.TRT01A, ADSL.TRTSDT, ADSL.TRTEDT<br>
**Decision** `exposure`

Carry planned and actual treatment and the two exposure dates from the single subject record.

**Check it.** For each study and subject check that repeated findings agree with ADSL, including any missing dates.

[%adam_bds](../reference/adam_bds.md) · [Worked example](findings.md) · [SAS definition](https://github.com/datastep-labs/sapling-sas/blob/main/macros/adam_bds.sas) · [Teaching check](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_bds.sas)

</section>

<section class="field-entry" markdown="1">

**ADVS · ADLB**

## PARAMCD · PARAM {#adam-bds-paramcd}

**From** VSTESTCD, VSSTRESU, VSPOS or LBTESTCD, LBSTRESU<br>
**Decision** `findings[].parameters`

Match the test, unit and optional qualifier to exactly one parameter. SBPSTD and SBPSUP are values of PARAMCD for standing and supine systolic pressure.

**Check it.** Check the same test and unit in two positions. Expect separate codes. Verify the unit in the label. This mapping never converts units.

[%adam_bds](../reference/adam_bds.md) · [Worked example](findings.md) · [SAS definition](https://github.com/datastep-labs/sapling-sas/blob/main/macros/adam_bds.sas) · [Teaching check](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_bds.sas)

</section>

<section class="field-entry" markdown="1">

**ADVS · ADLB**

## AVAL {#adam-bds-aval}

**From** VS.VSSTRESN or LB.LBSTRESN<br>
**Decision** `findings[].kind`, `findings[].missingResults`

Take the standardized numeric value for a mapped record. In the pilot the VS filter excludes five missing numeric results.

**Check it.** Check the raw value and unit using SRCVAR and SRCSEQ. Reconcile 16,415 to 16,410 VS rows and all 3,628 LB rows.

[%adam_bds](../reference/adam_bds.md) · [Worked example](findings.md) · [SAS definition](https://github.com/datastep-labs/sapling-sas/blob/main/macros/adam_bds.sas) · [Teaching check](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_bds.sas)

</section>

<section class="field-entry" markdown="1">

**ADVS · ADLB**

## ADT · ADY {#adam-bds-adt}

**From** VS.VSDTC or LB.LBDTC, ADSL.TRTSDT<br>
**Decision** `Fixed date handling`

Keep complete local dates. Compute relative day only when both dates are available. Day 1 is the treatment start.

**Check it.** A complete observation date can coexist with a missing relative day for an unexposed subject. Look for an unexpected Day 0.

[%adam_bds](../reference/adam_bds.md) · [Worked example](findings.md) · [SAS definition](https://github.com/datastep-labs/sapling-sas/blob/main/macros/adam_bds.sas) · [Teaching check](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_bds.sas)

</section>

<section class="field-entry" markdown="1">

**ADVS · ADLB**

## ABLFL · BASE {#adam-change-ablfl}

**From** ADT, ADY, AVAL, ASEQ within study, subject and PARAMCD<br>
**Decision** `findings[].baseline`

Choose the last nonmissing eligible value before Day 1. Prefer the larger sequence on the same date. Flag the chosen row Y and repeat its value in the group.

**Check it.** Reorder the small example. For S1, sequence 3 sets BASE to 100. Verify that the missing day cannot enter the baseline set.

[%adam_change](../reference/adam_change.md) · [Worked example](findings.md) · [SAS definition](https://github.com/datastep-labs/sapling-sas/blob/main/macros/adam_change.sas) · [Teaching check](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_change.sas)

</section>

<section class="field-entry" markdown="1">

**ADVS · ADLB**

## CHG · PCHG {#adam-change-chg}

**From** AVAL, BASE, analysis date and post-baseline eligibility<br>
**Decision** `findings[].baseline`

Calculate AVAL minus BASE for eligible post-baseline measurements. Multiply the difference by 100 and divide by BASE only when BASE is nonzero.

**Check it.** A result of 55 with baseline 0 has CHG of 55 and missing PCHG. With a missing baseline both changes are missing.

[%adam_change](../reference/adam_change.md) · [Worked example](findings.md) · [SAS definition](https://github.com/datastep-labs/sapling-sas/blob/main/macros/adam_change.sas) · [Teaching check](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_change.sas)

</section>

<section class="field-entry" markdown="1">

**ADVS · ADLB**

## AVISIT · AVISITN · AWLO · AWHI · AWTARGET · AWRANGE · AWU {#adam-visit-avisit}

**From** ADY and a table of inclusive windows<br>
**Decision** `findings[].visits`

Assign the matching visit, number, limits, target, readable range and unit in days. Retain records outside the windows without a visit assignment.

**Check it.** For Week 1 in the pilot, verify Days 5 and 11 both map to target Day 8. Check the first day beyond each edge separately.

[%adam_visit](../reference/adam_visit.md) · [Worked example](findings.md) · [SAS definition](https://github.com/datastep-labs/sapling-sas/blob/main/macros/adam_visit.sas) · [Teaching check](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_visit.sas)

</section>

<section class="field-entry" markdown="1">

**ADVS · ADLB**

## AWTDIFF · ANL01FL {#adam-visit-awtdiff}

**From** ADY, AWTARGET, AVAL, ASEQ within subject, parameter and visit<br>
**Decision** `findings[].windowTie`, `findings[].visits`

Choose the nearest eligible nonmissing value. Count calendar distance across the missing Day 0. For a tie the pilot chooses the later day, then the smaller sequence.

**Check it.** With target Day 8 and eligible results on Days 7 and 9, both distances are 1. Expect only Day 9 selected. Keep both records.

[%adam_visit](../reference/adam_visit.md) · [Worked example](findings.md) · [SAS definition](https://github.com/datastep-labs/sapling-sas/blob/main/macros/adam_visit.sas) · [Teaching check](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_visit.sas)

</section>

<section class="field-entry" markdown="1">

**Other uses**

## AVALC {#adam-bds-avalc}

**From** Standardized character value such as LB.LBSTRESC<br>
**Decision** `findings[].kind`

Use the character branch for a character parameter. The numeric pilot does not use this branch.

**Check it.** Read the original text at SRCSEQ and check its meaning against the mapped parameter. Skip numeric change calculations.

[%adam_bds](../reference/adam_bds.md) · [Worked example](findings.md) · [SAS definition](https://github.com/datastep-labs/sapling-sas/blob/main/macros/adam_bds.sas) · [Teaching check](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_bds.sas)

</section>

<section class="field-entry" markdown="1">

**Other uses**

## ADTF {#adam-date-adtf}

**From** Original ISO date text, partial-date rule<br>
**Decision** `Standalone partial= and flagvar=`

With explicit first or last imputation, flag an imputed day D and an imputed month and day M. With no imputation keep partial dates missing. The name is configurable.

**Check it.** Test a February in a leap year and a complete date. Inspect both date and flag. Check the source text is unchanged.

[%adam_date](../reference/adam_date.md) · [Worked example](subjects.md) · [SAS definition](https://github.com/datastep-labs/sapling-sas/blob/main/macros/adam_date.sas) · [Teaching check](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_date.sas)

</section>

<section class="field-entry" markdown="1">

**Checks**

## QCSTATUS · QCISSUE · QCROW {#adam-check-qcstatus}

**From** A completed ADSL, ADAE or findings dataset<br>
**Decision** `kind=`, `changes=`, `visitqc=`

Report structural issues by input row. An empty input fails. The check cannot decide whether a clinical definition is appropriate.

**Check it.** Corrupt a key in a disposable copy. Inspect the reported study, subject, row and issue. Check the untouched run separately.

[%adam_check](../reference/adam_check.md) · [Worked example](quality.md) · [SAS definition](https://github.com/datastep-labs/sapling-sas/blob/main/macros/adam_check.sas) · [Teaching check](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_check.sas)

</section>

<section class="field-entry" markdown="1">

**Checks**

## QCSTATUS · QCISSUE · NPROD · NREF · QCVAR · QCPROD · QCREF {#adam-compare-qcstatus}

**From** Independently derived datasets, a common key and variables<br>
**Decision** `by=`, `vars=`, `tol=`

Report key multiplicities and individual unequal values by key. Both empty inputs fail. Numeric tolerance defaults to zero.

**Check it.** Compare 30-day output with a seven-day reference. Expect four TRTEMFL differences. Inspect missing and duplicate keys before interpreting values.

[%adam_compare](../reference/adam_compare.md) · [Worked example](quality.md) · [SAS definition](https://github.com/datastep-labs/sapling-sas/blob/main/macros/adam_compare.sas) · [Teaching check](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_compare.sas)

</section>

The downloadable file lists each dataset and variable separately. It also includes two standalone examples and the QC outputs. Use it as a reading aid. It is not a study specification or a Define-XML document.
