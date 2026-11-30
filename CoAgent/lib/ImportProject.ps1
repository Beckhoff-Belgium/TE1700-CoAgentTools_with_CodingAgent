# ImportProject: copy the project-specific files (solution/source, documentation, rules, handoff) of an existing
# project into this repo. Agent-specific files are never imported. Without -Yes it only previews.

function Test-Pattern([string]$rel, [string[]]$patterns) {
    foreach ($p in $patterns) { if ($rel -like $p) { return $true } }
    $false
}

function Get-ImportPlan([string]$From) {
    $s = Get-Sources
    $src = (Resolve-Path -LiteralPath $From).Path
    if (-not (Test-Path -LiteralPath $src -PathType Container)) { throw "Not a folder: $From" }

    # file list: honor the source's own .gitignore when it is a git repo
    & git -C $src rev-parse --is-inside-work-tree *> $null
    $isGit = ($LASTEXITCODE -eq 0)
    $files = if ($isGit) { @(& git -C $src -c core.quotepath=off ls-files -co --exclude-standard) }
             else { @(Get-ChildItem -LiteralPath $src -Recurse -File -Force -Name) }
    $files = @($files | Where-Object { $_ } | ForEach-Object { $_.Trim('"') -replace '\\', '/' })

    $excl = @($s.importExclude); $noise = @($s.importNoise); $protect = @($s.importProtected)
    $agentFiles = @(); $noiseFiles = @()
    $keep = foreach ($f in $files) {
        if (Test-Pattern $f $excl) { $agentFiles += $f; continue }
        if (-not $isGit -and (Test-Pattern $f $noise)) { $noiseFiles += $f; continue }
        $f
    }
    $keep = @($keep)

    # TwinCAT solution folders go to Source\. If the source already has Source/, keep it 1:1.
    $hasSource = @($keep | Where-Object { $_ -like 'Source/*' }).Count -gt 0
    $solDirs = @()
    if (-not $hasSource) {
        $marks = @($keep | Where-Object { $_ -match '\.(sln|tsproj|plcproj)$' })
        $solDirs = @($marks | ForEach-Object { ($_ -split '/')[0] } | Where-Object { $_ } | Select-Object -Unique)
    }
    $plan = foreach ($f in $keep) {
        $dest = $f; $kind = 'project file'
        $top = ($f -split '/')[0]
        if ($hasSource -and $f -like 'Source/*') { $kind = 'solution/source' }
        elseif (-not $hasSource -and ($f -match '^[^/]+\.sln$' -or $top -in $solDirs)) { $dest = "Source/$f"; $kind = 'solution/source' }
        elseif ($f -match '^(doc|docs|rules)/' ) { $kind = 'documentation/rules' }
        elseif ($f -match '^[^/]+\.md$') { $kind = 'documentation/handoff' }
        $abs = Join-Path $script:RepoRoot $dest
        $state = 'new'
        if (Test-Path -LiteralPath $abs) {
            $same = (Get-FileHash -LiteralPath (Join-Path $src $f)).Hash -eq (Get-FileHash -LiteralPath $abs).Hash
            $state = if ($same) { 'unchanged' } else { 'conflict' }
            # the root README is a placeholder by design: the project's own README replaces it
            if ($state -eq 'conflict' -and $dest -eq 'README.md' -and (Get-Content -LiteralPath $abs -Raw) -match 'only a placeholder') { $state = 'replaces-placeholder' }
        }
        if (Test-Pattern $dest $protect) { $state = 'protected' }
        [pscustomobject]@{ from = $f; dest = $dest; kind = $kind; state = $state }
    }
    @{ src = $src; plan = @($plan); agentFiles = $agentFiles; noiseFiles = $noiseFiles; hasSource = $hasSource; solDirs = $solDirs }
}

function Invoke-ImportProject([string]$From, [switch]$Yes, [switch]$Force) {
    if (-not $From) { throw 'Use -From <folder of the existing project>.' }
    $r = Get-ImportPlan $From
    "Import from: $($r.src)"
    "Solution mapping: " + $(if ($r.hasSource) { 'Source/ kept 1:1' } elseif ($r.solDirs) { "folders to Source/: $($r.solDirs -join ', ')" } else { 'no TwinCAT solution found' })
    foreach ($g in ($r.plan | Group-Object kind)) { "  {0}: {1} file(s)" -f $g.Name, $g.Count }
    $by = $r.plan | Group-Object state
    foreach ($g in $by) { "  state {0}: {1}" -f $g.Name, $g.Count }
    foreach ($c in @($r.plan | Where-Object state -in 'conflict', 'protected')) { "  {0,-9} {1}" -f $c.state.ToUpper(), $c.dest }
    "Not imported (agent-specific): $($r.agentFiles.Count) file(s)"
    foreach ($a in ($r.agentFiles | Select-Object -First 25)) { "  - $a" }
    if ($r.noiseFiles.Count) { "Not imported (build/user files, source is not a git repo): $($r.noiseFiles.Count) file(s)" }
    $review = @($r.agentFiles | Where-Object { $_ -match '(^|/)(AGENTS|CLAUDE|GEMINI)\.md$' })
    if ($review) { "Review by hand: these agent files may hold project instructions worth porting: $($review -join ', ')" }

    if (-not $Yes) { 'Preview only. Re-run with -Yes to copy new files (conflicts are skipped unless -Force; protected files are never written).'; return }
    $n = 0
    foreach ($p in $r.plan) {
        if ($p.state -notin 'new', 'replaces-placeholder' -and -not ($Force -and $p.state -eq 'conflict')) { continue }
        $dst = Join-Path $script:RepoRoot $p.dest
        New-Item -ItemType Directory -Force (Split-Path $dst -Parent) | Out-Null
        Copy-Item -LiteralPath (Join-Path $r.src $p.from) -Destination $dst -Force; $n++
    }
    "$n file(s) copied."
    'Next: review README.md and the project section of AGENTS.md, then run the coagent-sync steps (Report, Select, Import, Link) if the toolkit should be refreshed.'
}
