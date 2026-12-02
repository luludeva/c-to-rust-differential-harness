# A Differential Testing Harness for Assessing the Validity of Reported Pass/Fail Decisions in LLM-Based C-to-Rust Translation

Code, experiment scripts and result files of the graduation thesis (University of Engineering and Technology, VNU Hanoi).
Every number reported in the thesis is computed by the scripts in `writing/scripts/` from the result files in `experiments/`.

## Layout

| Path | Content |
|---|---|
| `harness/` | The differential testing harness (Section 3.3 of the thesis): builds, execution lanes, comparison, evidence rules, records, metrics |
| `tests/` | Unit tests of the harness |
| `ci/`, `.github/workflows/` | Job definitions of the main run and of the validation checks, and the workflow that ran them on the measurement machines |
| `ci-results/` | Result files of the CI jobs whose outputs the thesis reports (environment, unit tests, validation checks, budget calibration); `ci-results/refs.json` gives the commit of each job's result branch, and `ci-results/code-at-commit/` the job files at the commits that ran the main run |
| `experiments/<nn>-<name>/` | Scripts (`scripts/`), inputs (`data/`) and result files (`results/`) of each experiment |
| `writing/` | LaTeX sources of the thesis, the macro generators (`scripts/`) and the generated macro files (`generated/`) |

## Experiments used by the thesis

| Experiment | Used for |
|---|---|
| `02-harvest-repro` | Reading and reproducing the published decisions of executables |
| `06-library-census` | Reading and reproducing the published decisions of libraries |
| `09-bnu-rules` | Classification rules of retained divergences (Appendix B) |
| `12-stderr-audit` | Normalization of standard error |
| `29-a3-labels` | Labels of equivalent and non-equivalent mutants used in the validation (Table 5.1, Appendix A.6) |
| `30-main-s0` | Main run: RQ1, RQ2 and RQ3 (Chapter 4) |
| `31-r9-check`, `32-robustness-s0`, `34-rq2-check` | Inspection of samples, case-design labels, second compiler (Section 4.1, Table 5.1, Appendix A.6) |
| `33-nonrep-evidence` | Causes of non-reproduced decisions |
| `36-heldout` | Held-out check of the harness |
| `37-rq2-san-supp`, `38-rq2-san-bound` | Rejections whose C program could not be built with sanitizers |
| `39-input-domain-check` | Check of the input domain |
| `40-review-counts` | Parts of the observation and concentration over cases |
| `41-lp-star` | Unresolved acceptances that already have a retained divergence (upper end of RQ3) |
| `42-sweep-a7` | Seeded faults detected at three budget levels on the pilot cases (Appendix A.5) |
| `43-r9-full-review` | Author's reading of the remaining inspected items (Section 5.3) |

## Reproducing the reported numbers

Requirements: Python 3.11 or later, and TeX Live with XeLaTeX and latexmk.

```
./reproduce.sh
```

The script regenerates every macro file in `writing/generated/` from the result files of this repository and builds `writing/main.pdf`.

## Pinned external artifacts

- TRACTOR Public Test Corpus: `DARPA-TRACTOR-Program/PUBLIC-Test-Corpus`, commit `37960ee08a7c644ee66e29855eca33903f702e67`
- Published translations and decisions: `UW-HARVEST/harvest-agentic-translate-results`, commit `38352c21068c8ebcf58457ee246cd97feefeea86`

Running the harness itself requires clones of both repositories at these commits, Clang, Rust, AFL++ and the sanitizer runtimes (versions in Appendix A.1 of the thesis).

## Scope of this repository

Included: the harness, its unit tests and the job definitions of the main run; for each experiment used by the thesis, its scripts, inputs and
result files, including the fixed prompts and evidence sheets of the model-assisted labeling steps (Appendix A.6); the LaTeX sources of the
thesis, the macro generators and the generated macro files.

Not included: the raw execution records of the main run (about 65 GB), which are available from the author on request. They are not
needed to reproduce the reported numbers.

Notes:
- Comments in the code are written in Vietnamese.
- Commit hashes in result files and generated files refer to the development repository, which is not public.
- The unit test logs in `ci-results/` keep the final part of each log (the test count and the outcome); the full logs are available on request.
- `ci-results/external/` holds a copy of `rust-toolchain.toml` of the TRACTOR corpus at the pinned commit (MIT License).
- `experiments/41-lp-star/scripts/fetch.sh` and `experiments/42-sweep-a7/scripts/fetch.sh` download raw records from the development
  repository and do not work from here; their result files are included.
- The labeling prompts are kept exactly as they were used, so they still name documents of the development repository.
