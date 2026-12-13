# Account for every subject

A subject is in DM but has no qualifying EX record. Should that subject disappear? The pilot keeps the row in ADSL, leaves the treatment dates missing and sets `SAFFL='N'`. Population membership and row retention are separate decisions.

**Goal** — one ADSL record per `STUDYID` and `USUBJID`. The examples below assume the [workshop sources](workshop.md) and a loaded library. Use a fresh session for exploratory calls, separate from a complete generated run.

## Inspect columns before choosing rules

```sas
%sdtm_inventory(lib=SDTM, domains=DM EX AE VS LB, out=work.ad_catalog)
PROC PRINT DATA=work.ad_catalog NOOBS;
  VAR domain variable datatype length;
RUN;
```

[`%sdtm_inventory`](../reference/sdtm_inventory.md) reads descriptors. The [pilot inventory](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/columns.csv) contains one row per column. It contains no observations. A descriptor can tell you `EXDOSE` is numeric. You still need a separate, authorized data review to establish the dose conventions, collected treatment names and missingness.

| Source | Verify in the data | Why the check matters |
|---|---|---|
| DM | A unique, complete study and subject key. Resolve duplicate keys through data review. | A duplicate can multiply every downstream event. |
| DM treatment columns | Planned and actual treatment values, including blank values for untreated subjects | The two values can differ. The pilot takes them from ARM and ACTARM. |
| EX | Unique `EXSEQ` per subject. Review dose, treatment, dates and chronology. | The earliest qualifying start and latest qualifying end can come from different records. |
| SUPP domains | Parent domain, IDVAR, IDVARVAL, QNAM and QVAL | A value attached to a different event may still look plausible. |

## Attach a qualifier only where it belongs

The [complete supplemental example](../reference/sdtm_supp.md) creates a single AE with `AESEQ=7` and a SUPPAE record with `IDVAR='AESEQ'`, `IDVARVAL='7'` and `QNAM='REVIEW'`.

```sas
%sdtm_supp(data=work.ex_ae, from=work.ex_supp, domain=AE,
           idvar=aeseq, qnam=review, out=ex_updated)
```

Check the matching study, subject and sequence. The row gains `REVIEW='Y'`. For subject-level SUPPDM, omit `idvar=` and check the parent on the subject key. Requested names become character columns. Resolve duplicate qualifiers, unlinked records and existing column names before proceeding. Never choose an arbitrary duplicate to force a merge.

[Run the supplemental check](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/sdtm_supp.sas) · [Inspect the source](https://github.com/datastep-labs/sapling-sas/blob/main/macros/sdtm_supp.sas)

## Define exposure explicitly

The pilot counts a positive dose and also counts zero for the named placebo. Dropping every zero would leave some treated participants outside the exposure window. Counting every zero could include interruptions.

```sas
%adam_adsl(data=SDTM.DM, from=SDTM.EX,
           where=(exdose > 0 OR (exdose = 0 AND extrt IN ('PLACEBO'))),
           planned=ARM, actual=ACTARM,
           endrule=start, safety=exposed, out=work.adsl)
%adam_check(data=work.adsl, kind=ADSL, out=work.qc_adsl)
```

| Decision | Pilot behavior | Review question |
|---|---|---|
| `where=` | Qualifying rows only contribute dates. | Does a zero dose represent placebo, missed treatment or something else? |
| `planned=` and `actual=` | Copy ARM and ACTARM to TRT01P and TRT01A. | Does the study derive actual treatment from dosing instead? |
| `endrule=start` | For an absent end date, use the row's start. If this supplies the chosen last date, mark `TRTEDTF='Y'`. | Is a single-day assumption justified? Use `require` to require complete ends. |
| `safety=exposed` | Mark qualifying subjects Y and others N. | Is exposure sufficient for membership? Use `none` and program a distinct rule if needed. |

In this pilot, ADSL has **306 subjects**. Of these, 254 qualify for the example safety population and 52 do not. Six selected last dates use the start-date fallback. Review these six dates because an event window anchored on them could move. `FEXSEQ` and `LEXSEQ` identify the EX rows that supply `TRTSDT` and `TRTEDT`. Join each sequence with both subject keys. Where dates tie, the lower EXSEQ supplies the first start and the higher supplies the last end.

## Check the time scale

A SAS date counts calendar days. With treatment starting 1 March 2024, 29 February is Day −1, 1 March is Day 1 and 2 March is Day 2. There is no Day 0. A timestamp with an offset retains its written calendar date. A study requiring conversion to a common time zone needs a separate time rule.

[`%adam_date`](../reference/adam_date.md) handles explicit `none`, `first` and `last` choices for partial dates. For `2024-02`, the last-day rule gives 29 February with a day imputation flag of `D`. With no imputation, the date stays missing. The first-day rule for `2024` gives 1 January and flags missing month precision with `M`. A malformed complete date needs correction. Do not silently downgrade an impossible date to a partial one.

## Verify the handoff to events

1. Reconcile keys in both directions. Equal counts can conceal a missing subject paired with an extra one.
2. Select an untreated subject and confirm that no exposure dates have appeared.
3. For an exposed subject, reconstruct first and last dates from the qualifying EX rows. Include a tied date or a missing end if available.
4. Check `WORK.QC_ADSL` and investigate each `QCISSUE`. A structural pass still permits a wrongly chosen dose rule.

[ADSL call and output](../reference/adam_adsl.md) · [Synthetic ADSL check](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_adsl.sas) · [Date check](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_date.sas) · [Next, classify the events](events.md)
