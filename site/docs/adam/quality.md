# Decide what a passing check proves

A clean log, a matching event flag and a qualified macro library answer three different questions. Start with the one you need to resolve.

| Question | Evidence to inspect | What it cannot establish |
|---|---|---|
| Can I reproduce a small known answer? | [One teaching check for each public macro](https://github.com/datastep-labs/sapling-sas-lab/tree/main/qc) | Complete release coverage |
| Did the study program keep the right records and obey structural rules? | `WORK.AD_SUMMARY`, `WORK.AD_QC` and the SAS log | Correct interpretation of every study decision |
| Can a second implementation reproduce each key and value? | Independent reference data, comparison report and discrepancy record | Suitability of an unreviewed shared assumption |
| Does the installed version pass its specified tests on this host? | Installation qualification (IQ) and operational qualification (OQ) for that version | Study validation, site approval or regulatory acceptance |

## Reproduce a known answer

Start with [`%describe`](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/describe.sas) or [`%adam_change`](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/adam_change.sas). The check supplies its own inputs and expected results. Use a fresh SAS session, load the matching macros and make `_checks.sas` accessible from the working directory. In remote SAS, an include path is resolved on the server. If necessary, edit the include in a working copy to use the absolute path to the helper.

Inspect `WORK.QC_RESULTS` and the end of the log. Explain any missing test or difference. A missing `LAB PASS` message requires investigation. See the [complete teaching index](https://github.com/datastep-labs/sapling-sas-lab/blob/main/qc/README.md) for all 75 public macros.

## Check the shape of the data

Use [`%adam_check`](../reference/adam_check.md) with `kind=ADSL`, `ADAE`, `BDS` or `BDSC`. Choose change and visit checks when those derivations exist. For example, the pilot checks ADVS like this.

```sas
%adam_check(data=work.advs, kind=BDS, changes=yes, visitqc=yes, out=work.qc_advs)
```

Read `QCSTATUS`, `QCISSUE` and `QCROW` together. A row can have several issues. Start with a key or input problem before investigating a dependent calculation.

| Finding | Inspect first | Resolution to verify |
|---|---|---|
| `EMPTY_INPUT` | Upstream errors, filters and source snapshot | Establish why no data reached the check |
| `MISSING_KEY` or `DUPLICATE_KEY` | Study, subject and analysis sequence | Reconcile identity and row grain before joining |
| `EXPOSURE_PARTIAL` or `EXPOSURE_ORDER` | First and last EX records, end-date policy | Both boundaries form a coherent interval, or both are missing where permitted |
| `REUSED_SOURCE` | Domain and original sequence within subject | Confirm the intended one-to-one observed record mapping |
| `PARAM_MAP` | Test, unit, position, code and label | Confirm one consistent meaning per parameter |
| `BASELINE`, `CHG` or `PCHG` | Eligibility, tied records, zero and missing baselines | Independently recalculate the selected record and change |
| `WINDOW`, `DISTANCE` or `SELECTED_MISSING` | Bounds, missing Day 0, target and eligibility | Rebuild the eligible candidates and verify the winning row |

## Compare two independently programmed datasets

The workshop's [event check](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/check-events.sas) constructs `WORK.REF_EVENTS` directly from EX and AE. The final comparison is short.

```sas
%adam_compare(
     data = work.adae
   , from = work.ref_events
   , by   = studyid usubjid aeseq
   , vars = trtemfl teunkfl
   , out  = work.event_review
)
```

[`%adam_compare`](../reference/adam_compare.md) expects a complete unique key on each side. Compare categorical flags exactly. Numeric tolerance is absolute and defaults to zero. If columns require different tolerances, compare them in separate calls with a documented rationale for each. Compare missingness explicitly, including special numeric missing values.

| QCISSUE | Meaning and next check |
|---|---|
| `EMPTY_INPUTS` | Both sides empty. Verify data, scope and earlier log messages. |
| `DUPLICATE_KEY` or `MISSING_KEY` | Resolve the key. `NPROD` and `NREF` help locate the problem. |
| `PRODUCTION_ONLY` or `REFERENCE_ONLY` | Trace exclusions, joins and source snapshots on both sides. |
| `VALUE` | Read `QCVAR`, `QCPROD` and `QCREF`. Return to the original records and check the rule revision. |

A value mismatch generates a row per differing variable. Count distinct failed keys separately from the number of discrepancies. Two empty inputs fail. A pass cannot detect an error shared by both programs. Try the [intentional mismatch](workshop.md#5-prove-the-check-can-fail) to confirm your check detects a known defect.

## Read the evidence for this version

For the single-period pilot, a separate R calculation compared **580,798 values** per run across 80 dataset and variable combinations. The checks covered 3,060 values in ADSL, 16,674 in ADAE, 459,480 in ADVS and 101,584 in ADLB. The absolute tolerance for AVAL, BASE, CHG and PCHG was `1e-10`. All other compared values used exact agreement. The 30-, 14- and 7-day variants each matched their own reference. These counts cover the compared columns, not every possible ADaM variable.

A separate SAS query matched both event flags for each of 1,191 event keys per run. A 30-day program compared against a seven-day reference produced **four** differences. See the [clean result](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/observed/window-30.log) and the [failure](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/observed/challenge.log).

For the 1.11.0 qualification run on SAS 9.4 M9, the recorded results were **357 installation checks**, **444 operational cases** with **4,618 checks**, and **425 separate known-answer comparisons**. All passed in the reference environment. These are execution results awaiting independent review. An organization needs its own assessment on the intended installation.

## Qualify an installation in DataStep Studio

These commands require a build with the Sapling 1.11.0 qualification tools. DataStep Studio 1.0.0 does not include them. Check your installed version and use the matching instructions provided with your qualification package.

Use the separately supplied qualification package for the exact macro version. The public teaching files and the historical assessment are unsuitable as substitutes for that package. Keep the original ZIP and verify its supplied checksums.

1. Extract the package and read `index.html`, the intended use and the installation guide. Use a trusted workspace and an approved test profile. Keep production credentials and study data out of test evidence.
2. Run **Sapling → Validate Installation**. Select the extracted root containing `macros/` and `validation/`. The extension verifies expected files and uses an independent SAS session.
3. Run **Sapling → Run Macro QC**. It starts with installation checks. A failed installation stops the operational suite.
4. Choose **Sapling → Export Validation Report** after each run whose record you need. Preserve the verified ZIP. Open `report.html` and inspect the planned checks, actual results and log evidence.
5. For `FAIL`, record the discrepancy and affected scope. For `INCOMPLETE`, identify the missing or interrupted step. Investigate before repeating the test. For `PASS`, review warnings, applicability, deviations and change impact before sign-off.

For a new version, preserve the old version's evidence and open a separate change record. Reference the environment, version and package hash, requirement, case, expected and actual results, root cause, corrective action, rerun and reviewer decision. An automated report never signs on a reviewer's behalf.

[Production licensing and qualification support](mailto:datastep.studio@gmail.com) · [License](https://github.com/datastep-labs/sapling-sas/blob/main/LICENSE) · [Return to the guide](index.md)
