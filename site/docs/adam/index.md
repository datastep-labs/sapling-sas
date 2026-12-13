# From SDTM to ADaM

**What changes if follow-up ends 7 days after the last dose instead of 30?** In the public pilot, four events change classification. All 1,191 events remain in ADAE. This guide shows you where the decision lives, how it becomes SAS, and how to prove which records changed.

[Run the workshop](workshop.md){ .md-button .md-button--primary }
[Read the generated SAS](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/window-30/derive.sas){ .md-button }

[Watch the walkthrough](https://datastep-studio.pages.dev/sapling-book/workshop/) · [Get the SAS starter and offline workshop](https://datastep-studio.pages.dev/sapling-book/workshop/#downloads) · [Open the browser editor](https://datastep-studio.pages.dev/sapling-book/workshop/editor.html)

[Download the field guide](https://datastep-studio.pages.dev/sapling-book/workshop/Sapling-ADaM-Field-Guide.pdf) for a 12-page workshop with a fillable review sheet.

## Choose your starting point

| You have | Start here | What you will take away |
|---|---|---|
| Five minutes and a browser | [Change one rule in the book](https://datastep-studio.pages.dev/sapling-book/adam/09-rule-workshop/) | A prediction you can check against recorded SAS runs |
| A SAS session and the public data | [Run the pilot](workshop.md) | ADSL, ADAE, ADVS, ADLB and an independent event check |
| One column you need to explain | [Find a variable](variables.md) | Source fields, controlling rules, worked examples and checks in one place |
| DM, EX and supplemental domains | [Build the subject spine](subjects.md) | Exposure dates, source keys and a reconciled subject count |
| An adverse event definition | [Classify events](events.md) | A boundary table for complete, partial and unknown dates |
| Longitudinal measurements | [Map findings](findings.md) | A parameter map, a baseline decision and one analysis record per window |
| A protocol and statistical analysis plan | [Edit the metadata](metadata.md) | A versioned rule sheet, its source references and a reviewable SAS program |
| A local coding assistant | [Work with an agent](agents.md) | A limited set of inputs, a change report and a handoff to a reviewer |
| A mismatch, a new installation or a new release | [Check and qualify](quality.md) | A way to isolate the problem and collect the right evidence |

## Follow a value

Suppose an AE starts 14 days after the last qualifying dose. First find `TRTEDT` in ADSL. Follow `LEXSEQ` to EX and check the end-date rule. Next find the original `AESTDTC` through `STUDYID`, `USUBJID` and `AESEQ`. Compare its calendar date to the **inclusive** upper bound. The answer is yes at 14 days and no at 7. A subject count could hide this change if another event for that subject still qualifies.

| Evidence | What you can establish |
|---|---|
| [Rule sheet](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/window-30/study.adam-plan.json) | Which choices the programmer supplied |
| [Column inventory](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/columns.csv) | Whether fields exist with the expected types |
| [Trace](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/window-30/rules-trace.json) | Which source fields and decisions contribute to a target |
| [SAS draft](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/window-30/derive.sas) | Which statements SAS will execute after setup |
| [Row counts](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/window-30/ad_summary.csv) | Which rows were retained or excluded and whether structural checks failed |
| [Independent SAS check](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/check-events.sas) | Whether a second calculation agrees on event keys and flags |
| [Recorded challenge](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/observed/challenge.log) | Whether the check detects a deliberately different rule |

## What this release covers

Sapling SAS **1.11.0** implements a single treatment period, DM and EX, onset-based event timing, and observed numeric or character findings with explicit mappings. You can run the macros in a SAS program without a generator. DataStep Studio can also create the program from structured metadata.

The examples use the public CDISCPILOT01 data. The study decisions in the exercises are illustrative. A match with these figures establishes reproducibility for these choices. It says nothing about whether they are appropriate for a different protocol.

!!! warning "Before adapting this example"
    Check the approved analysis plan, data specifications, controlled terminology and applicable standards for your study. Study-specific populations, worsening, treatment switches, time-of-day decisions, new parameters, unit conversions, submission metadata and independent review remain separate work. Structural checks cannot certify CDISC conformance or approve a release.

Use the [CDISC ADaM standards and implementation guides](https://www.cdisc.org/standards/foundational/adam) for normative guidance. The subject-level and basic data structure examples draw on [ADaMIG 1.3](https://sastricks.com/cdisc/ADaMIG_v1.3.pdf). Review the separate Occurrence Data Structure guidance for adverse events.

## Source and use

Read the [SAS definitions](https://github.com/datastep-labs/sapling-sas/blob/main/macros/README.md), run the [lab programs](https://github.com/datastep-labs/sapling-sas-lab/tree/main/macro-examples) and inspect the [teaching checks](https://github.com/datastep-labs/sapling-sas-lab/tree/main/qc). Production use requires a paid license subject to any applicable Early Access terms in your [license](https://github.com/datastep-labs/sapling-sas/blob/main/LICENSE). Contact DataStep Labs at [datastep.studio@gmail.com](mailto:datastep.studio@gmail.com) for production pricing and the version-specific qualification package.
