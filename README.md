# Python-Skills

Skills for Python development at Deltares, for GitHub Copilot CLI.

## Install

```powershell
copilot plugin marketplace add Deltares-research/plugins
copilot plugin install python@deltares
```

The `deltares` marketplace is defined in [Deltares-research/plugins](https://github.com/Deltares-research/plugins). If you
added `Deltares-research/Python-Skills` as the marketplace before, run `copilot plugin marketplace remove deltares`
first.

To sync the skills into `~/.copilot/skills` from a clone instead, run `.\scripts\sync-skills.ps1` (add `-WhatIf` for a
dry run). To run it automatically after a pull or branch switch, enable the git hooks once:

```powershell
git config core.hooksPath .githooks
```

Use either the plugin or the sync on a machine, not both, or each skill loads twice.

## Layout

```text
.github/plugin/plugin.json        plugin manifest (bundle version)
skills/<name>/SKILL.md            one folder per skill, with its guides in references/
scripts/                          sync of the skills into ~/.copilot/skills
.githooks/                        runs the sync after a pull or branch switch
```

## Run the evals

Each skill has evals in `evals/<skill>/eval.yaml`. To run them with Copilot, see [docs/testing.md](docs/testing.md).

## Releasing

Bump `version` in `.github/plugin/plugin.json` on every release. Installed users only get an update when that string
changes.
