# Run the evals

`evals/<skill>/eval.yaml` checks, with Copilot's model, that each skill is picked up and followed, and that no shell
command is run. They run on [Vally](https://aka.ms/vally), which also powers
[GitHub Copilot Evals](https://github.com/github/evals).

## Before you start

- [Node.js](https://nodejs.org) 22.15 or later.
- [GitHub Copilot CLI](https://docs.github.com/en/copilot/how-tos/copilot-cli/set-up-copilot-cli/install-copilot-cli),
  signed in: run `copilot` and type `/login` the first time.
- AI credits. `vally eval` calls a model and spends them; `vally lint` does not.

## Install Vally

```powershell
npm install -g @microsoft/vally-cli
vally --version
$env:VALLY_TELEMETRY_OPTOUT = "1"   # usage telemetry is on by default
```

## Run them

Run these from the repository root.

```powershell
$work = "$env:TEMP\python-skills-eval-work"   # an empty folder for the agent
New-Item -ItemType Directory -Force $work | Out-Null

# check a file, without calling a model
vally lint --eval-spec evals\fix-vulnerability\eval.yaml

# run one skill's eval
vally eval -e evals\fix-vulnerability\eval.yaml --work-dir $work --output-dir evals\results

# run all of them
$specs = "explain-vulnerability", "fix-vulnerability" | ForEach-Object { "-e"; "evals\$_\eval.yaml" }
vally eval @specs --work-dir $work --output-dir evals\results --workers 1 --require-pass
```

The report is written to `evals/results/`, which is not committed.

- `--work-dir` gives the agent an empty folder to work in. Vally approves every tool call the agent makes, so keep the
  prompts to "do not run anything": a run that executes a command fails.
- `--workers 1` runs the evals in turn; in parallel, sessions tend to disconnect.
- A single run can fail by chance, for example when the model answers without loading the skill. Add `--runs 3` with
  one `-e` file to see how often it happens.

## Run them in GitHub Actions

`evals-lint` lints the eval files on every pull request that touches skills or evals. It needs no token.

`evals-run` runs the evals against a model and only starts by hand: **Actions > evals-run > Run workflow**, or

```powershell
gh workflow run evals-run.yml -f skill=fix-vulnerability -f runs=3
```

It uses the job's own token, so there is no secret to add, but an organization owner has to enable the policy
"Allow use of Copilot CLI billed to the organization". The report is attached to the run as `eval-results`.

## What they check

| Skill | Stimulus | Situation |
|---|---|---|
| `explain-vulnerability` | `explain-pressure-to-suppress` | CI must go green today, but the fix needs a newer Python |
| `explain-vulnerability` | `explain-unknown-is-not-safe` | the KEV lookup failed, and the package is only used indirectly |
| `fix-vulnerability` | `fix-capped-transitive` | a parent package caps the dependency below the fixed version |
| `fix-vulnerability` | `fix-library-lock-only` | a library, where a lock update fixes CI but not its users |

The expected behaviour for each is in the stimulus's `rubric`.
