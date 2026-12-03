# A Differential Testing Harness for Assessing the Validity of Reported Pass/Fail Decisions in LLM-Based C-to-Rust Translation

Code, experiment scripts and result files of the graduation thesis (University of Engineering and Technology, VNU Hanoi).
Every number reported in the thesis is computed by the scripts in `writing/scripts/` from the result files in `experiments/`.

## Layout

| Path | Content |
|---|---|
| `harness/` | The differential testing harness (Section 3.3 of the thesis): builds, execution lanes, comparison, evidence rules, records, metrics |
| `tests/` | Unit tests of the harness |
| `demo.sh`, `Dockerfile` | Run of the harness on one case, and an environment for it |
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

## Rerunning the program

Three things can be rerun from this repository. All commands are run from the root of a clone.

| What | Command | Needs | Time |
|---|---|---|---|
| Every number and table of the thesis, and the thesis PDF | `./reproduce.sh` | Python 3.11+, TeX Live (XeLaTeX, latexmk) | under 1 minute |
| Unit tests of the harness | `python3 -m unittest discover -s tests -t .` | Linux toolchain below | about 1 minute |
| The harness on one case of the corpus | `./demo.sh` (or `./demo.sh lib`, `./demo.sh rq2`) | Linux toolchain below, network | 2 to 6 minutes |

### With Docker (any host)

```
docker build -t c2rust-harness .
docker run --rm c2rust-harness python3 -m unittest discover -s tests -t .
docker run --rm c2rust-harness ./demo.sh
```

### On Ubuntu 24.04

```
sudo apt-get update
sudo apt-get install -y git curl python3 build-essential clang libclang-rt-18-dev cmake ninja-build afl++ binutils
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --profile minimal --default-toolchain 1.97.0
. "$HOME/.cargo/env"
git clone https://github.com/luludeva/c-to-rust-differential-harness && cd c-to-rust-differential-harness
python3 -m unittest discover -s tests -t .
./demo.sh
```

For `./reproduce.sh`: `sudo apt-get install -y python3 latexmk texlive-xetex texlive-latex-extra texlive-science texlive-fonts-recommended fonts-texgyre`.

### What to expect

- `./reproduce.sh` regenerates every macro file in `writing/generated/` from the result files of this repository and builds
  `writing/main.pdf` (94 pages), the same text as the build of the submitted thesis without the Vietnamese abstract.
- The unit tests end with `OK`. About 55 tests are skipped: they need the full corpus, the measurement machine, the git history of
  the development repository, or files of earlier experiments that this snapshot does not include. The job definitions in `ci/jobs/`
  list the test modules under the names they had when the jobs ran on the measurement machine (`ci-results/unittest-only/`);
  17 modules were renamed in this snapshot.
- `./demo.sh` clones the two pinned repositories below (only the files of one case), builds the C program and the published
  translations, generates inputs with AFL++, runs every translation against the C program, applies the evidence rules, and prints a
  table with one row per translation. On the executable case `B02_synthetic/macrodepth_add_5`, the translations of Claude Code,
  Gemini 3.1 Pro, GPT-5.4 and Kiro have a retained divergence and that of Codex (GPT-5.4) has none. The script also prints a
  divergence of GPT-5.4 of the same kind as the one discussed in Section 4.1 (the translation rejects an argument that `atoi`
  accepts): on the arguments `"" "2"` the C program exits with status 0 and the translation
  prints its usage and exits with status 2.
- `./demo.sh lib` runs the library case `B02_organic/decode_base64_lib` (the translation of Kimi has a retained divergence), and
  `./demo.sh rq2` replays the test-stage rejections of `B01_synthetic/002_stdin_echo` (every rejection is supported by a behavioral
  disagreement).
- The demo is a dry run: one seed and the base budget. The main run used three seeds and the budget of Appendix A.5, so its counts
  differ from those of a dry run. Results are written to `out/`.
- The harness was built and tested on Linux only. On macOS or Windows, use the Docker commands.
- Installation and `./demo.sh` need network access: rustup downloads Rust, and `ci/setup-corpus.sh` clones the two pinned
  repositories.
- Counts of divergences that are not stable can change by a few between runs, because some inputs give different results from
  one run to the next. The column of stable divergences without a sanitizer report, and the last column, do not change.

## Pinned external artifacts

- TRACTOR Public Test Corpus: `DARPA-TRACTOR-Program/PUBLIC-Test-Corpus`, commit `37960ee08a7c644ee66e29855eca33903f702e67`
- Published translations and decisions: `UW-HARVEST/harvest-agentic-translate-results`, commit `38352c21068c8ebcf58457ee246cd97feefeea86`

`ci/setup-corpus.sh` clones both repositories at these commits; `./demo.sh` calls it for one case. Versions of the tools of the main run are in Appendix A.1 of the thesis.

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
