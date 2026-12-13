# Decide when an event qualifies

**Question** — an event starts on 17 March. The last dose was 10 March. Does a seven-day interval include the event? Yes. It starts exactly seven calendar days after the last dose. An otherwise identical event on 18 March falls outside.

## State the decision before writing SAS

For this exercise, use the calendar date of onset. Include starts on or after the first qualifying dose through the last qualifying dose plus the stated number of days. The two endpoints are inclusive. Preserve unknowns. Do not infer worsening from a continuing event.

| Evidence | Decision |
|---|---|
| All three dates present and `TRTSDT ≤ ASTDT ≤ TRTEDT + days` | `TRTEMFL='Y'` |
| All three dates present and onset outside that interval | `TRTEMFL='N'` |
| Missing onset or missing exposure boundary | Leave `TRTEMFL` blank and set `TEUNKFL='Y'` |
| Malformed complete dates, reversed complete dates, duplicate event keys or unmatched subjects | Stop and investigate the inputs |

Use elapsed calendar days for the upper limit. `ASTDY` is a study day relative to **first** exposure. It cannot replace `ASTDT - TRTEDT`.

## Try six records first

The [small SAS exercise](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_ae.sas) constructs three subjects. S1 has exposure from 1 to 10 March 2024. S2 has exposure from 1 to 20 March. S3 has no qualifying dates. All values below are synthetic.

```sas
%adam_ae(data=qc_demo_ae, from=qc_demo_sl, days=7, out=o)
```

| Subject | AESEQ | AESTDTC | TRTEMFL | TEUNKFL | Reason |
|---|---:|---|---|---|---|
| S1 | 1 | 2024-02-29 | N | blank | Began before dosing, even though it continued after dosing |
| S1 | 2 | 2024-03-01 | Y | blank | First day counts |
| S1 | 3 | 2024-03-17 | Y | blank | Last included day |
| S1 | 4 | 2024-03-18 | N | blank | First excluded day |
| S2 | 5 | 2024-03 | blank | Y | The day of onset is unknown |
| S3 | 6 | 2024-03-15 | blank | Y | Exposure is unknown |

Try changing the interval to **8**. Only S1's fourth event moves into the interval. Update a copy of the expected result only after explaining the change. To derive dates without classifying emergence, use `days=none`.

## Connect the metadata to the result

The [seven-day sheet](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/window-7/study.adam-plan.json) contains the following decision inside `adverseEvents`.

```json
{
  "mode": "onset",
  "days": 7,
  "basis": "Illustrative inclusive 7-day onset rule. No worsening assessment."
}
```

It produces these calls in the [generated program](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/window-7/derive.sas), with guards between them.

```sas
%adam_ae(data=SDTM.AE, from=work.adsl, days=7, out=work.adae)
%adam_check(data=work.adae, kind=ADAE, out=work.qc_adae)
```

The call copies the source event variables, joins the subject treatment and exposure dates and derives analysis dates. Inspect `AESTDTC` alongside `ASTDT`. Complete timestamps contribute the written local calendar date. Missing or partial dates stay missing. A start on the day of first treatment may precede the dose by clock time. A date-only rule cannot resolve that distinction.

## Investigate a difference

The [workshop](workshop.md) produces 1,191 event records. At seven days, 1,112 qualify, 53 fall outside and 26 remain unknown. In this example the 26 unknowns have missing analysis onset dates and available first treatment dates. Count them separately before applying any reporting policy.

1. Find the event by `STUDYID`, `USUBJID` and `AESEQ`. Compare its original and derived dates.
2. Follow `FEXSEQ` and `LEXSEQ` in ADSL to the corresponding EX records. Verify dose selection, missing end dates and the selected treatment interval.
3. Calculate the two bounds independently. Count from the calendar date of the last dose.
4. Check whether the analysis and reference used the same approved rule revision. Keep both drafts, both rule references and the failed comparison.

!!! note "Why the book's earlier calculation can differ"
    [Chapter 8](https://datastep-studio.pages.dev/sapling-book/adam/08-adae/) teaches a specific imputation rule for incomplete onsets. This workshop preserves uncertainty. A difference caused by the two specifications is a reason to document and resolve the intended rule. Matching counts by silently changing imputation would conceal the decision.

For multi-period attribution, worsening of ongoing events, imputed onset windows or alternative safety definitions, stop here and design the study-specific algorithm. Check the applicable CDISC Occurrence Data Structure guidance before planning submission variables.

[Macro syntax and output](../reference/adam_ae.md) · [Derivation trace](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/window-7/rules-trace.json) · [Independent program](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/check-events.sas) · [Map findings next](findings.md)
