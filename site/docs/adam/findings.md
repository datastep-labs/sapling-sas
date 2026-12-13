# Turn measurements into analysis records

A participant has two systolic blood pressure readings in mmHg, one standing and one supine. Grouping by test and unit alone could assign the standing baseline to a supine follow-up. The pilot treats position as part of the parameter definition.

The working example uses **[the complete ADVS and ADLB program](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/window-30/derive.sas)**. Run it in the [workshop](workshop.md) and inspect its intermediate tables. The extracts below explain the calls.

## 1. Decide what a row means

| Source | Test | Standardized unit | Position | PARAMCD | Retained rows |
|---|---|---|---|---|---:|
| VS | SYSBP | mmHg | SUPINE | SBPSUP | 2,736 |
| VS | DIABP | mmHg | SUPINE | DBPSUP | 2,736 |
| VS | SYSBP | mmHg | STANDING | SBPSTD | 5,469 |
| VS | DIABP | mmHg | STANDING | DBPSTD | 5,469 |
| LB | ALT | U/L | — | ALT | 1,814 |
| LB | AST | U/L | — | AST | 1,814 |

The [rule sheet](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/window-30/study.adam-plan.json) maps `test`, `unit` and optional `qualifierValue` to `code` and `label`. The generator writes `WORK.MAP_VS` and `WORK.MAP_LB`. A numeric call reads the standardized numeric result. A character call uses the standardized character result and writes `AVALC`. Choose one value type per call.

```sas
%adam_bds(data=SDTM.VS, from=work.adsl, domain=VS, map=work.map_vs,
          where=(NOT MISSING(VSSTRESN)),
          qual=VSPOS, kind=numeric, out=work.rows_vs)
```

Follow `SRCDOM`, `SRCVAR` and `SRCSEQ` back to the original record with study and subject keys. For a supine systolic measurement, check VS, VSSTRESN, the original VSSEQ, SYSBP, mmHg and SUPINE. Confirm that the reported unit corresponds to the value. The map does no unit conversion.

If a selected record cannot be mapped, check spelling, capitalization, blank units and missing qualifiers. A new combination needs a documented decision. Avoid filtering it away to make the program pass.

[Full call and output](../reference/adam_bds.md) · [Check a mapping](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_bds.sas)

## 2. Choose a baseline and a change population

```sas
%adam_change(data=work.rows_vs, where=(NOT MISSING(ady) AND ady < 0),
             post=(ady > 0), out=work.changes_vs)
```

The pilot uses the latest eligible nonmissing value **before Day 1** within study, subject and parameter. `NOT MISSING(ady)` matters because SAS numeric missing values sort below zero. Within the latest date the larger sequence wins. A separate condition controls change eligibility.

Use the [unsorted test series](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_change.sas) to check the arithmetic. For S1, Day −1 has two candidates. Selecting sequence 3 sets BASE to 100 for all six S1 records.

| Subject | Day | ASEQ | AVAL | ABLFL | BASE | CHG | PCHG |
|---|---:|---:|---:|---|---:|---:|---:|
| S1 | −1 | 2 | 95 | | 100 | . | . |
| S1 | −1 | 3 | 100 | Y | 100 | . | . |
| S1 | 7 | 4 | 90 | | 100 | −10 | −10 |
| S1 | 8 | 6 | . | | 100 | . | . |
| S1 | 9 | 5 | 108 | | 100 | 8 | 8 |
| S2 | 8 | 2 | 55 | | 0 | 55 | . |
| S3 | 8 | 1 | 91 | | . | . | . |

For an eligible row, `CHG = AVAL − BASE`. With a nonzero baseline, `PCHG = 100 × CHG / BASE`. S2 illustrates why a valid absolute change need not have a percentage. S3 has no baseline, so neither change is available.

The `through-day-1` metadata choice allows Day 1 into the baseline set and starts changes on Day 2. Use it only when justified. Same-day pre-dose and post-dose records require time information and a separate specification.

[Baseline algorithm](../reference/adam_change.md) · [Change the metadata](metadata.md)

## 3. Mark an analysis record without discarding the rest

The [small visit example](../reference/adam_visit.md) defines a window from Days 6 to 10 around target Day 8. Days 7 and 9 are equally close. With `tie=later`, Day 9 wins. With `tie=earlier`, Day 7 wins. On the same day the **smaller sequence** wins. This differs from the baseline tie rule.

The full pilot's first weekly window spans **Days 5 through 11**, also targeting Day 8. It excludes missing results from selection and keeps all records that reached the visit step. The 26 windows are disjoint.

| Item | Inspect |
|---|---|
| Window membership | `AVISIT`, `AVISITN`, `AWLO`, `AWHI`, `AWTARGET` |
| Distance | `AWTDIFF` accounts for the missing Day 0. Day −1 is one calendar day away from Day 1. |
| Selection | One eligible row marked `ANL01FL='Y'` per represented group and window with an eligible candidate |
| Outside a window | Retain the record. Check that the analysis flag remains blank. |

Assigning a visit and selecting a record are different actions. An in-window measurement can lose to a better candidate. A reporting denominator should use the specified analysis set.

[Visit checks](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_visit.sas) · [Visit definition](https://github.com/datastep-labs/sapling-sas/blob/main/macros/adam_visit.sas)

## 4. Reconcile all stages

| Check in the public pilot | ADVS | ADLB |
|---|---:|---:|
| Source records | 16,415 | 3,628 |
| Records mapped to parameters | 16,410 | 3,628 |
| Baseline flags | 1,016 | 508 |
| Nonmissing CHG | 13,390 | 3,068 |
| Analysis visit flags | 6,306 | 2,984 |

A spot check is `1,016 = 254 × 4` for the VS baseline flags and `508 = 254 × 2` for LB. Verify the actual group keys as well. Aggregate equality alone cannot show whether every group received the intended record.

[Inspect the checks](quality.md) · [Edit mappings and windows](metadata.md)
