# sync-skills.ps1 — mirror the git-tracked skills from this repo to the Copilot CLI user
# directory (~/.copilot/skills/<name>/). Built to run after `git pull` (via the git
# post-merge / post-checkout hooks) or manually at any time.
#
# A "skill" is any folder containing a SKILL.md anywhere under skills/. Grouped skills
# (skills/<group>/<name>/SKILL.md) deploy FLAT as <name>, matching how Copilot
# discovers personal skills one level under its skills/ dir.
#
# Pruning: renamed/deleted skills are removed from the destination, but ONLY skills that
# a previous run of this tool deployed (tracked in .sync-manifest-python.json, separate from any other skills repo).
# Skills you authored by hand directly in ~/.copilot/skills are never touched: a source skill
# whose deploy name is already taken by a folder not in the manifest is skipped with a warning.
#
# Usage:
#   sync-skills.ps1 [-WhatIf]                        (dry-run: report, change nothing)
[CmdletBinding()]
param(
    [switch]$WhatIf
)

$ErrorActionPreference = 'Stop'

# Derive the repo root from this script's own location (<repo>\scripts\sync-skills.ps1)
# instead of hardcoding a drive path — so the script keeps working wherever the repo is
# checked out across machines/sessions .
$RepoRoot   = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$SkillsRoot = Join-Path $RepoRoot 'skills'

# Decides each skill's deployed folder name.
. (Join-Path $PSScriptRoot 'skill-naming.ps1')
$DestSkills = Join-Path $HOME '.copilot\skills'

function Get-SourceSkills {
    # Map of <deploy name> -> <source skill dir>, found at any depth. Colliding leaf names are
    # group-prefixed by Get-SkillDeployName; a residual clash warns and keeps the first.
    $map = [ordered]@{}
    $all = Get-AllSkillDirs $SkillsRoot
    foreach ($dir in $all) {
        $name = Get-SkillDeployName -SkillDir $dir -SkillsRoot $SkillsRoot -AllSkillDirs $all
        if ($map.Contains($name)) {
            Write-Warning "Duplicate deploy name '$name' (both '$($map[$name])' and '$dir'); keeping the first."
        } else {
            $map[$name] = $dir
        }
    }
    return $map
}

function Sync-ToDestination {
    param([System.Collections.Specialized.OrderedDictionary]$Sources)

    if (-not $WhatIf) { New-Item -ItemType Directory -Force -Path $DestSkills | Out-Null }

    $manifestPath = Join-Path $DestSkills '.sync-manifest-python.json'
    $prev = @()
    if (Test-Path $manifestPath) {
        try { $prev = @((Get-Content $manifestPath -Raw | ConvertFrom-Json).skills) } catch { $prev = @() }
    }
    $owned = @()

    # 1. Mirror each source skill folder into <DestSkills>\<skill> (updates + intra-skill deletes).
    #    /MIR deletes destination-only files, so never run it on a folder we did not deploy.
    foreach ($skill in $Sources.Keys) {
        $src = $Sources[$skill]
        $dst = Join-Path $DestSkills $skill
        if ((Test-Path $dst) -and $prev -notcontains $skill) {
            Write-Warning "[copilot] skipped '$skill': '$dst' exists and was not deployed by this tool. Rename or remove it to deploy the repo's skill."
            continue
        }
        $owned += $skill
        if ($WhatIf) {
            Write-Output "[copilot] would mirror '$skill'"
        } else {
            # /MIR mirrors tree, /NJH /NJS /NP /NDL quiet it down. robocopy exit codes 0-7 are success.
            $null = robocopy $src $dst /MIR /XF .env .env.* *.key /NJH /NJS /NP /NDL /R:2 /W:1
            if ($LASTEXITCODE -ge 8) { Write-Warning "[copilot] robocopy failed for '$skill' (code $LASTEXITCODE)" }
            else { Write-Output "[copilot] mirrored '$skill'" }
        }
    }

    # 2. Prune skills we deployed before that no longer exist in source.
    $stale = $prev | Where-Object { $_ -and -not $Sources.Contains($_) }
    foreach ($skill in $stale) {
        $dst = Join-Path $DestSkills $skill
        if (Test-Path $dst) {
            if ($WhatIf) { Write-Output "[copilot] would prune removed skill '$skill'" }
            else { Remove-Item -Recurse -Force $dst; Write-Output "[copilot] pruned removed skill '$skill'" }
        }
    }

    # 3. Rewrite the manifest with the skills this tool owns (skipped names are left out).
    if (-not $WhatIf) {
        @{ skills = @($owned); updatedAt = (Get-Date).ToString('o') } |
            ConvertTo-Json | Set-Content -Path $manifestPath -Encoding utf8
    }
}

try {
    # An empty skills/ means "prune what we deployed"; a missing one means something is wrong.
    if (-not (Test-Path $SkillsRoot -PathType Container)) { Write-Warning "$SkillsRoot not found; nothing changed"; exit 0 }
    $sources = Get-SourceSkills

    Write-Output "== syncing $($sources.Count) skill(s) -> copilot =="
    Sync-ToDestination -Sources $sources
    Write-Output "done."
} catch {
    Write-Output "sync-skills error: $_"
}
exit 0
