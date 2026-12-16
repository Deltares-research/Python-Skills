# Skill-naming helpers, dot-sourced by sync-skills.ps1.

function Get-AllSkillDirs {
    # Every skill source dir under $SkillsRoot, at any depth (the dir containing a SKILL.md).
    param([Parameter(Mandatory)][string]$SkillsRoot)
    if (-not (Test-Path $SkillsRoot)) { return @() }
    @(Get-ChildItem -Path $SkillsRoot -Recurse -Filter 'SKILL.md' -File | ForEach-Object { $_.Directory.FullName })
}

function Get-SkillDeployName {
    # Flat deploy name for one skill. Normally the skill folder's own leaf name; but when two or
    # more skills anywhere in the tree share that leaf name, each collides -> prefix with the
    # immediate parent (group) folder, e.g. skills/gis/review + skills/llm/review become
    # 'gis-review' and 'llm-review'. A top-level skill (directly under skills/) has no group
    # folder to prefix with, so it keeps the bare leaf (and the caller warns if that still clashes).
    param(
        [Parameter(Mandatory)][string]$SkillDir,
        [Parameter(Mandatory)][string]$SkillsRoot,
        [Parameter(Mandatory)][AllowEmptyCollection()][string[]]$AllSkillDirs
    )
    $leaf = Split-Path $SkillDir -Leaf
    $sameLeaf = @($AllSkillDirs | Where-Object { (Split-Path $_ -Leaf) -ieq $leaf })
    if ($sameLeaf.Count -le 1) { return $leaf }

    $parent   = (Split-Path $SkillDir -Parent).TrimEnd('\', '/')
    $rootFull = $SkillsRoot.TrimEnd('\', '/')
    if ($parent -ieq $rootFull) { return $leaf }   # top-level skill: no group to prefix
    $group = Split-Path $parent -Leaf
    return "$group-$leaf"
}
