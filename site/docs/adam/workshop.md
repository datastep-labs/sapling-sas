# Run the pilot and find four changed events

**Allow 15 minutes.** You need SAS 9.4, Sapling 1.11.0 and the public lab files. This exercise uses a new SAS session for each derivation. It writes analysis data to WORK. Keep your usual study session separate.

Want to explore before setting up SAS? [Try the three recorded outcomes in the book](https://datastep-studio.pages.dev/sapling-book/adam/09-rule-workshop/).

## 1. Choose one setup

[Download the 1.11.0 starter](https://datastep-studio.pages.dev/sapling-book/workshop/#downloads) to run the example independently of your editor. Check the version printed in your SAS log. DataStep Studio 1.0.0 bundles Sapling 1.10.0. If that is your installation, choose the standalone path in a fresh SAS session.

=== "Public lab"

    Use [sapling-sas-lab](https://github.com/datastep-labs/sapling-sas-lab/tree/main/) for **inputs and programs** and [sapling-sas](https://github.com/datastep-labs/sapling-sas/blob/main/macros/README.md) for **macro definitions**. Put the lab's `sdtm/` and `adam-workshop/` directories on the SAS server. Load the matching library with DataStep Studio or the [library loader](https://github.com/datastep-labs/sapling-sas/blob/main/macros/sapling.sas). If using the loader, set `spl_root` to the directory that contains `macros/`.

    Edit the server path below. Submit this block first.

    ```sas
    %LET workshop = /project/sapling-sas-lab/adam-workshop;
    %LET spl_xpt = /project/sapling-sas-lab/sdtm;
    %INCLUDE "&workshop./prepare.sas";
    ```

    Look for `Six source datasets are ready in a temporary read-only library.` If this message is missing, stop at the first error. Check the path and the six XPT filenames. DS is available for inspection and is unused in these four derivations.

    Submit the reviewed draft, check the log and then run the independent event program.

    ```sas
    %INCLUDE "&workshop./window-30/derive.sas";
    %LET qc_days = 30;
    %INCLUDE "&workshop./check-events.sas";
    ```

=== "Standalone starter"

    Unzip the starter. Transfer `macros/`, `data/` and `adam-workshop/` together to the SAS server. Use the directory containing all three as `spl_root`. The [launcher](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/run-pilot.sas) loads the library, prepares temporary sources, runs the named example and checks it.

    ```sas
    %LET spl_root = /project/Sapling-ADaM-1.11.0;
    %LET pilot_days = 30;
    %INCLUDE "&spl_root./adam-workshop/run-pilot.sas";
    ```

    The launcher accepts exactly 30, 14 or 7. It reads the supplied file in that window's directory. To test an edited program, submit your saved SAS file explicitly after preparing the inputs in a new session.

In both setups, begin with a clean session and use paths visible to the **SAS server**. Paths in the examples are placeholders. Review copied code before execution. Do not assign an existing study library as the workshop's temporary SDTM library.

## 2. Reconcile the records

Check `WORK.AD_SUMMARY` before looking at any treatment flags. These figures come from the [30-day run](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/window-30/ad_summary.csv).

| Target | Source | Read | Retained | Excluded | Structural failures |
|---|---|---:|---:|---:|---:|
| ADSL | DM | 306 | 306 | 0 | 0 |
| ADAE | AE | 1,191 | 1,191 | 0 | 0 |
| ADVS | VS | 16,415 | 16,410 | 5 | 0 |
| ADLB | LB | 3,628 | 3,628 | 0 | 0 |
| **Total** | | **21,540** | **21,535** | **5** | **0** |

Five VS records lack a numeric standardized result. The VS rule excludes them. The LB rule keeps missing results. Confirm both choices in the [metadata](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/window-30/study.adam-plan.json). Before trusting a zero failure count, make sure all four output rows exist, input minus output equals exclusions and `checks` equals output rows.

## 3. Read the independent answer

The [check program](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/check-events.sas) queries qualifying EX records directly, joins to the original events and calculates expected flags. It uses neither the derived ADSL dates nor the production event flags as its reference. It compares `TRTEMFL` and `TEUNKFL` by study, subject and event sequence.

```text
PILOT EVENT QC | days=30 | compared=1191 | differences=0
PILOT FLAGS | Y=1116 | N=49 | unknown=26
```

These lines come from the [recorded SAS log](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/observed/window-30.log). A clean log alone would not demonstrate that the interval was right.

## 4. Change one decision

Open the [metadata editor](metadata.md). Select **Adverse events**, set **Days after last dose** to **7** and review the rationale. Inspect the generated change from `days=30` to `days=7`. Save both files. The sheet preserves decisions and the SAS file contains the program.

Repeat the setup in a new session. For the public lab, use `window-7/derive.sas` and `qc_days = 7`. For the starter, use `pilot_days = 7`. Repeat with 14 to check the inclusive boundary.

| Days after last dose | Emergent | Non-emergent | Unknown | Independent differences | Files |
|---:|---:|---:|---:|---:|---|
| 30 | 1,116 | 49 | 26 | 0 | [SAS](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/window-30/derive.sas) · [Log](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/observed/window-30.log) |
| 14 | 1,116 | 49 | 26 | 0 | [SAS](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/window-14/derive.sas) · [Log](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/observed/window-14.log) |
| 7 | 1,112 | 53 | 26 | 0 | [SAS](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/window-7/derive.sas) · [Log](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/observed/window-7.log) |

All rows count **events**. One onset falls 13 days after the last dose and three fall 14 days after. Their eligibility changes when the interval drops to 7. They remain present. The 26 unknowns remain unknown.

**What happens to the participant count?** The four events belong to three people. Two still have another qualifying event. Counting distinct participants with at least one qualifying event gives 217 at 30 and 14 days and 216 at seven days. The [recorded aggregates](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/observed/outcomes.json) and the separate SAS count agree.

## 5. Prove the check can fail

Only in this exercise, use a fresh 30-day run with the **seven-day** comparator. For the lab, change only `qc_days` in step 1. For the starter, run the 30-day example first and submit the following comparison in the same session.

```sas
%LET qc_days = 7;
%INCLUDE "&spl_root./adam-workshop/check-events.sas";
```

The deliberate mismatch produces this [failure](https://github.com/datastep-labs/sapling-sas-lab/blob/main/adam-workshop/observed/challenge.log).

```text
PILOT EVENT QC | days=7 | compared=1191 | differences=4
ERROR: [pilot] Investigate WORK.EVENT_REVIEW. Do not accept the result.
```

Filter `WORK.EVENT_REVIEW` to `QCSTATUS='FAIL'`. Expect `QCISSUE='VALUE'`, `QCVAR` naming the treatment-emergent flag, `QCPROD='Y'` and `QCREF='N'`. Trace the four keys into `WORK.REF_EVENTS` and compare `onset - last_date`. Keep the failed log. Resolve the intended rule from the specification and run both sides again in a clean session.

**What did this test establish?** The comparator can detect this particular rule change. It cannot establish that the rule is clinically appropriate. For a real study, use a separately reviewed specification and independently implemented calculations for every relevant endpoint.

[Next, follow exposure dates back to EX](subjects.md){ .md-button }
