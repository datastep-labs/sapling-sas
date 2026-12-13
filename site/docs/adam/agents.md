# Let an agent review a change

Give the agent a small, answerable task. **Which outputs might change if the event interval changes?** Ask for the field paths, dependent datasets and tests to rerun. A qualified reviewer resolves the study policy.

The `datastep adam` commands run locally. They read the supplied inputs, write their answer to standard output and have no SAS submission step. For a hosted AI client, check the client's data policy separately. Text you paste into a client may leave your environment.

## Rehearse on public data

This exercise requires a CLI that supports `datastep adam`. DataStep Studio 1.0.0 predates these commands. If they are unavailable, open the [browser editor](https://datastep-studio.pages.dev/sapling-book/workshop/editor.html), change the treatment interval and use **Changes** and **Rule trace**. You can compare the saved summaries in the [review chapter](https://datastep-studio.pages.dev/sapling-book/stats/15-review-a-change/).

Install the DataStep Studio CLI. Open a terminal in the lab's [`adam-workshop` folder](https://github.com/datastep-labs/sapling-sas-lab/tree/main/adam-workshop). Confirm that `datastep adam` lists the actions. These examples use only the public teaching files.

### 1. Check both plans and estimate the impact

```sh
datastep adam check window-30/study.adam-plan.json columns.csv
datastep adam check window-7/study.adam-plan.json columns.csv
datastep adam impact window-30/study.adam-plan.json columns.csv window-7/study.adam-plan.json
```

Look for `DRAFT_FOR_REVIEW`. For these two files the changed paths are `adverseEvents.basis` and `adverseEvents.days`. The `inspect` list is `["ADAE"]`. This lists possible effects based on metadata. It cannot predict how many records change. The number comes from comparing runs.

An exposure change has a wider reach. For example, changing which EX rows count as treatment can move subject dates, event eligibility and the relative day of measurements. Review all downstream outputs in that case.

### 2. Trace the decision and inspect the draft

```sh
datastep adam trace window-7/study.adam-plan.json columns.csv
datastep adam draft window-7/study.adam-plan.json columns.csv
```

`trace` returns JSON with the rule list. `draft` returns SAS on success. Find `days=7` and confirm the join to ADSL. The [saved pilot trace](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/window-7/rules-trace.json) contains the trace entries. The [saved program](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/window-7/derive.sas) contains the corresponding code.

To retain a draft in a POSIX shell without replacing an earlier one, write to a new directory and check the exit code before renaming the file.

```sh
(
  set -eu
  mkdir review-7
  datastep adam draft window-7/study.adam-plan.json columns.csv > review-7/draft.tmp
  mv review-7/draft.tmp review-7/derive.sas
)
```

Use a new directory name for each run. A failed operation can print a JSON diagnostic and return a nonzero exit code. Keep that diagnostic out of the executable program. A shell redirection to an existing `derive.sas` would truncate it even if the command fails.

### 3. Check a completed run

Run reviewed SAS in a dedicated session using the [workshop instructions](workshop.md). Export only the aggregate `WORK.AD_SUMMARY` with its original column names. To rehearse on a saved result, use the following command.

```sh
datastep adam review window-7/study.adam-plan.json columns.csv window-7/ad_summary.csv
```

`STRUCTURAL_CHECKS_PASSED` means the expected output rows, rule fingerprint, basic counts and structural failure totals reconcile. A fingerprint identifies a revision. It cannot establish the provenance of the underlying records or prove a calculation correct.

**Test the guard.** Run the same command with `window-30/ad_summary.csv`. Although the row counts are identical, the rule fingerprint differs. The review should return `BLOCKED` with a nonzero exit status. Preserve both revisions. Never edit the fingerprint to obtain a pass.

### Challenge the counts, too

A balanced total can still conceal a missing record. Suppose ADAE reports 1,191 input rows, 1,190 output rows, one exclusion and 1,190 passing checks. The arithmetic works. The onset rule retains every event, so the review returns `BLOCKED`. A single unexplained loss in ADSL also blocks the review.

The [recorded SAS test](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/observed/count-guard.log) reran the generated count check on a temporary ADAE copy with one event removed. The invalid indicator changed from 0 to 1. The pilot explicitly excludes five missing numeric VS results. Confirm exactly which keys were excluded. Swapping one event for another can leave totals unchanged.

| Result | Next action |
|---|---|
| `BLOCKED` | Read `issues`, fix the inputs or reconcile revisions, and repeat the check. |
| `DRAFT_FOR_REVIEW` | Inspect the referenced plan, mappings, trace and generated SAS. |
| `INVESTIGATE` | Inspect the local log and failing records in `WORK.AD_QC`. |
| `STRUCTURAL_CHECKS_PASSED` | Review exclusions and perform independent numerical and clinical checks. |

## Use an MCP client

The `sas_adam_plan` tool accepts metadata **as text**. It has no file-reading, code execution, approval or write action. Restrict the client's tool permissions independently. A client with other tools can have capabilities beyond this one.

| Action | Inputs | Returns |
|---|---|---|
| `pilot` | No additional arguments | Public example sheet |
| `inventory` | No additional arguments | SAS code to collect descriptors |
| `check` | `rules` JSON text and `columns` CSV text | Validation, target names and fingerprints |
| `trace` | Same | Validation plus source-to-target rules |
| `impact` | Same plus `revised` JSON text | Edited field paths and datasets to inspect |
| `draft` | `rules` and `columns` | A SAS draft for review |

Try this instruction with the **public** metadata.

> Use only sas_adam_plan. Check the original and revised rule sheets against the supplied column inventory. Stop if a rule is missing. Identify changed fields and outputs. Explain how to test the first included date, last included date, first excluded date and an unknown onset. Leave every study decision unchanged. Return an open-questions list for a human reviewer.

Keep SAP excerpts, source observations, subject identifiers, credentials and row-level reports out of the agent request. Check the contents of `cues` and `basis` before sharing a sheet. The local CLI additionally supports `decisions local-plan.txt` to mark candidate passages and `review` for aggregates. Neither operation is exposed by this MCP tool.

## What to retain

Record the plan revision, inventory snapshot, library version, rule fingerprint, program checksum, reviewer, open decisions and independent comparison. The rule fingerprint and column signature do not identify a data transfer. Record its controlled identifier separately. Use the reviewed study process for approvals.

[Rule dictionary](metadata.md) · [Study comparison and release qualification](quality.md)
