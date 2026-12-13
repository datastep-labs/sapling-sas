# Edit the metadata and create a SAS program

**Yes, you get a real `.sas` file.** The rule sheet is your editable specification. The generator checks it against a column inventory and produces a draft you can read, save, compare and run with Sapling. Saving a sheet does not execute SAS. Changing it later does not change a SAS file you already saved.

[Open the pilot rules](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/window-30/study.adam-plan.json){ .md-button }
[Inspect the matching SAS](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/window-30/derive.sas){ .md-button }

Working backwards from an output? [Look up a variable](variables.md) to see which metadata to edit and how to check the result.

## The files to keep together

| File | Owner and purpose | When it changes |
|---|---|---|
| `columns.csv` | Source programmer. One record per column, with domain, variable and type | A new transfer, domain, name or type warrants a fresh inventory |
| `study.adam-plan.json` | Analysis programmer and reviewer. Structured decisions and their sources | Every rule change, including the rationale |
| `derive.sas` | Generated draft. Contains the macro calls, mapping tables, checks and rule trace | Regenerate after each approved revision and compare with the prior code |
| `rules-trace.json` | Machine-readable explanation of target variables | Regenerate alongside the program |
| `ad_summary.csv` | Aggregate results exported from SAS | Recreate for every run. Do not copy the previous summary into a new revision. |

## Change the public example

1. [Open the browser editor](https://datastep-studio.pages.dev/sapling-book/workshop/editor.html) or open **ADaM rule editor.html** in the [standalone starter](https://datastep-studio.pages.dev/sapling-book/workshop/#downloads). In DataStep Studio builds with **Sapling → Draft ADaM Program from a Plan**, you can also choose **Open visual rule editor**.
2. Select **Adverse events**. Change **Days after last dose** from **30** to **7**. Read the updated basis. The teaching example updates its illustrative sentence. Review your own plan references explicitly.
3. In **Changes**, confirm which fields moved. In **Rule trace**, find `ADAE.TRTEMFL` and `TEUNKFL`. In **SAS preview**, find `days=7` in `%adam_ae`.
4. Save both outputs. In the standalone editor choose **Save rules** and **Save SAS**. Inside VS Code choose **Open rules** and **Open SAS**, then save the untitled documents under new names. Keep the original revision.
5. To resume, use **Open files** and select the JSON sheet with its inventory CSV. You can compare your revision to the supplied [seven-day rules](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/window-7/study.adam-plan.json) and [program](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/window-7/derive.sas).
6. Review the saved draft and run it using the [workshop setup](workshop.md). A SAS session must have the macros loaded and the source library assigned. These setup details stay outside the generated derivation.

**Try a broken edit.** Enter −1 for the interval. The editor must block SAS generation. Restore 7. Next set the first VS window's high day to 12 while the next low day is 12. Both ends are inclusive, so the two windows overlap. Restore 11 and verify that the draft returns.

## Start a real study

### Inventory the approved transfer

Choose **Prepare the SDTM inventory call**. Edit the libref and domains. Include any selected supplemental domains. Assign the source library read-only in a dedicated session. Run [`%sdtm_inventory`](../reference/sdtm_inventory.md) and export the metadata to a new CSV. The minimum header is `domain,variable,datatype`. Use `CHAR` or `NUM` for type.

```csv
domain,variable,datatype,length
AE,STUDYID,CHAR,12
AE,DOMAIN,CHAR,2
AE,USUBJID,CHAR,11
AE,AESEQ,NUM,8
```

These four rows illustrate the format. A complete inventory needs all referenced fields. See the [pilot file](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/columns.csv). Do not use the example inventory for a study with a different schema.

### Record decisions with their sources

Open an authorized plain-text plan in VS Code. Select the relevant paragraphs and choose **Find decisions in the active plan**, or select **Start a blank rule sheet**. Save the result with the suffix `.adam-plan.json` for field help. The text option identifies candidate passages and line numbers. It leaves unresolved choices blank. It does not interpret the protocol.

Keep excerpts local. `cues` can include confidential text. Reference the approved document, revision and section in each `basis` field. For example, a short reference can identify the section defining qualifying doses. The reference itself cannot authorize a rule. Record the review separately.

### Check the field dictionary

| Field | Permitted choices and effect |
|---|---|
| `schema`, `study`, `library`, `periods` | `sapling-adam/1`, exact STUDYID, assigned source libref and `1`. The generator handles one treatment period. |
| `planDigest`, `cues` | SHA-256 of source text when supplied, plus optional review passages. Use an empty string and empty array for a manually authored sheet with no source text. |
| `exposure.doses` | `positive`, `positive-or-listed-zero` or `all`. Only the second choice accepts a nonempty `zeroDoseTreatments` list of exact EXTRT values. |
| `exposure.planned`, `exposure.actual` | Character DM columns for planned and actual treatment. Check values as well as types. |
| `exposure.endRule`, `exposure.safety` | `require` or `start` for an absent EX end. `exposed` generates SAFFL. `none` omits this population rule. [Detailed behavior](subjects.md) |
| `adverseEvents.mode`, `adverseEvents.days` | `skip` omits ADAE. `dates` derives dates only. Both take JSON `null` for days. `onset` requires an integer from 0 to 99,999. [Boundary cases](events.md) |
| `findings[].domain`, `kind` | A distinct two-letter findings domain per entry. Use `numeric` or `character`. |
| `scope`, `missingResults` | `all-records` expects a map for all selected records. `listed-tests` limits to listed tests. Choose `keep` or `exclude` for missing standardized results. Reconcile all exclusions. |
| `qualifier`, `parameters[]` | One optional character source field. Map each `test`, `unit` and `qualifierValue` to a unique meaning using `code` and `label`. The code has up to eight uppercase letters, digits or underscores and cannot start with a digit. |
| `baseline` | `before-day-1`, `through-day-1` or `none`. Character findings require `none`. [Worked calculations](findings.md) |
| `windowTie`, `visits[]` | `none` with an empty list, or `earlier` or `later` with disjoint windows. Each window has a unique name and number and nonzero integer day bounds satisfying `low ≤ target ≤ high`. |
| `supplemental[]` | A selected parent `domain`, distinct requested QNAMs in `names` and a `basis`. Require matching SUPP columns. DM joins by subject and the other domains use their numeric sequence. |

Use plain text in labels and rationales. The generator rejects unknown keys, unsafe fragments and unrecognized choices. If a rule requires a custom expression or a design outside this dictionary, write a separately documented program and tests. Do not encode SAS instructions in free text.

### Generate and review

Choose **Check rules and draft SAS** and select the matching inventory. Fix every reported problem in the sheet or source inventory. Keep the code review, rule review and run review separate.

- **Before running**, inspect filter conditions, joins, imputation, tie handling, unit mappings and output names. Compare the rule and inventory fingerprints printed in the draft header.
- **After running**, inspect `WORK.AD_RULES`, `WORK.AD_SUMMARY`, `WORK.AD_QC` and the SAS log. Confirm every expected dataset is present. Reconstruct the study results independently.
- **After a change**, retain the old and new metadata, program diff, inputs, logs and reviewer decision. If separately written SAS supplements the draft, keep it under version control so regeneration cannot silently remove it.

[Automate repeatable checks with the CLI](agents.md) · [Investigate a discrepancy](quality.md)
