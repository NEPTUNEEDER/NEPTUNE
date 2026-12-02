# R211 — fail-closed public source inventory for a new repository with no runtime yet.
# This test does not validate licenses, gameplay or compilation.
[CmdletBinding()]
param(
    [string]$RepoRoot = '',
    [switch]$SelfTest
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($RepoRoot)) { $RepoRoot = Join-Path $PSScriptRoot '..' }

function Get-ForbiddenReason([string]$Path) {
    $p = $Path.Replace('\', '/')
    if ($p -match '(^|/)\.\.(/|$)') { return 'TRAVERSAL' }
    if ($p -match '(?i)(^|/)bcpack-tables\.bin$') { return 'BCPACK_TABLE' }
    if ($p -match '(?i)(^|/)(GAME|target|cache|shader-cache|private|secrets)(/|$)') { return 'PRIVATE_OR_GENERATED_TREE' }
    if ($p -match '(?i)(^|/)\.env($|\.)') { return 'ENV_FILE' }
    if ($p -match '(?i)\.(exe|dll|sys|xvd|rpf|pak|zip|7z|rar|png|jpg|jpeg|webp|bmp|mp4|dxil|dxbc|spv|bin|pdb|pem|pfx|p12|key)$') { return 'BINARY_OR_SECRET_FORMAT' }
    return $null
}

function Assert-PlainText([byte[]]$Bytes, [string]$Path) {
    if ($Bytes.Length -gt 524288) { throw ('R211_TEXT_TOO_LARGE ' + $Path) }
    if ([Array]::IndexOf($Bytes, [byte]0) -ge 0) { throw ('R211_EMBEDDED_NUL ' + $Path) }
    if ($Bytes.Length -ge 2 -and $Bytes[0] -eq 0x4d -and $Bytes[1] -eq 0x5a) {
        throw ('R211_PE_HEADER_IN_TEXT ' + $Path)
    }
    try {
        $strict = New-Object System.Text.UTF8Encoding($false, $true)
        [void]$strict.GetString($Bytes)
    } catch {
        throw ('R211_INVALID_UTF8 ' + $Path)
    }
}

function Assert-NativeCi([string]$Workflow) {
    # Normalize CRLF before the line-anchored gate checks on Windows.
    $Workflow = $Workflow.Replace("`r`n", "`n")
    # R235: every mandatory command must belong to one enabled native job.
    if ([regex]::Matches($Workflow, '(?m)^  windows-native:$').Count -ne 1) {
        throw 'R235_NATIVE_JOB_DUPLICATED_OR_MISSING'
    }
    $nativeJob = [regex]::Match($Workflow, '(?ms)^  windows-native:\n.*?(?=^  [A-Za-z][A-Za-z0-9_-]*:|\z)')
    if (-not $nativeJob.Success) { throw 'R235_NATIVE_JOB_MISSING' }
    if ($nativeJob.Value -cmatch '(?m)^ {4}(?:if|continue-on-error):|^ {8}(?:if|continue-on-error):') {
        throw 'R235_NATIVE_CI_SKIPPED_OR_ADVISORY'
    }
    # Static fail-closed contract. Execution is checked by a separate required CI job.
    $required = @(
        '(?m)^  windows-native:$',
        '(?m)^    needs: publication-policy$'
        '(?m)^    runs-on: windows-2022$'
        '(?m)^      - name: Exact native source identity$'
        '(?m)^      - name: Rust format$'
        '(?m)^      - name: Strict Rust Clippy$'
        '(?m)^      - name: Native Rust regression tests$'
        '(?m)^      - name: Cross-format Git blob SHA-1 and SHA-256$'
        '(?m)^      - name: Native executable build$'
        '(?m)^      - name: R228 bounded native import scan$'
        '(?m)^      - name: Native executable positive and negative$',
        '(?m)^      - name: R222 native Windows import TLS differential$',
        '(?m)^          \$observed = @\(& \$script -RepoRoot \$env:GITHUB_WORKSPACE\)$',
        '(?m)^      - name: R230 native x64 machine code differential$',
        '(?m)^          \$entryResults = @\(& cargo\.exe test --locked --offline --test native_entry -- --nocapture --test-threads=1\)$',
        '(?m)^      - name: R233 fixed synthetic PE entry differential$',
        '(?m)^          \$mappedResults = @\(& cargo\.exe test --locked --offline --test mapped_entry -- --nocapture --test-threads=1\)$',
        '(?m)^      - name: R234 fixed Win64 synthetic IAT callback differential$',
        '(?m)^          \$bridgeResults = @\(& cargo\.exe test --locked --offline --test import_bridge -- --nocapture --test-threads=1\)$',
        '(?m)^      - name: R235 bounded host work budget differential$',
        '(?m)^          \$budgetResults = @\(& cargo\.exe test --locked --offline --test work_budget -- --nocapture --test-threads=1\)$'
    )
    foreach ($pattern in $required) {
        if ($nativeJob.Value -cnotmatch $pattern) { throw ('R211_NATIVE_CI_INCOMPLETE ' + $pattern) }
    }
    # The four cargo gates must run the exact commands, not an inert step name.
    foreach ($gate in @(
        @{ Name = 'Rust format'; Run = 'cargo fmt --all -- --check' }
        @{ Name = 'Strict Rust Clippy'; Run = 'cargo clippy --all-targets --locked -- -D warnings' }
        @{ Name = 'Native Rust regression tests'; Run = 'cargo test --locked -- --test-threads=1' }
        @{ Name = 'Native executable build'; Run = 'cargo build --locked' }
    )) {
        $pattern = '(?m)^      - name: ' + [regex]::Escape($gate.Name) + '\n        run: ' + [regex]::Escape($gate.Run) + '$'
        if ($nativeJob.Value -cnotmatch $pattern) { throw ('R235_NATIVE_CARGO_COMMAND_MISMATCH ' + $gate.Name) }
    }
    # A named differential may not borrow its command from an earlier step.
    foreach ($gate in @(
        @{ Name = 'R222 native Windows import TLS differential'; Run = '          $observed = @(& $script -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R230 native x64 machine code differential'; Run = '          $entryResults = @(& cargo.exe test --locked --offline --test native_entry -- --nocapture --test-threads=1)' }
        @{ Name = 'R233 fixed synthetic PE entry differential'; Run = '          $mappedResults = @(& cargo.exe test --locked --offline --test mapped_entry -- --nocapture --test-threads=1)' }
        @{ Name = 'R234 fixed Win64 synthetic IAT callback differential'; Run = '          $bridgeResults = @(& cargo.exe test --locked --offline --test import_bridge -- --nocapture --test-threads=1)' }
        @{ Name = 'R235 bounded host work budget differential'; Run = '          $budgetResults = @(& cargo.exe test --locked --offline --test work_budget -- --nocapture --test-threads=1)' }
    )) {
        $stepPattern = '(?ms)^      - name: ' + [regex]::Escape($gate.Name) + '\n.*?(?=^      - name:|\z)'
        $step = [regex]::Match($nativeJob.Value, $stepPattern)
        $runPattern = '(?m)^      - name: ' + [regex]::Escape($gate.Name) + '\n        shell: pwsh\n        run: \|\n          \$ErrorActionPreference = ''Stop''$'
        $commandPattern = '(?m)^' + [regex]::Escape($gate.Run) + '$'
        if (-not $step.Success -or $step.Value -cnotmatch $runPattern -or $step.Value -cnotmatch $commandPattern) {
            throw ('R235_NATIVE_STEP_COMMAND_MISPLACED ' + $gate.Name)
        }
    }
    # R236 is compiled on the GitHub runner, never queried as a physical GPU.
    # Bind the exact command and checks to one named Windows-native step.
    $native = [regex]::Match($Workflow, '(?ms)^  windows-native:\n(?<job>.*?)(?=^  [A-Za-z0-9_.-]+:\n|\z)')
    if (-not $native.Success) { throw 'R236_NATIVE_GATE_MISSING windows-job' }
    $job = $native.Groups['job'].Value
    if ($job -cmatch '(?m)^    (if|continue-on-error):') { throw 'R236_NATIVE_GATE_MISSING windows-skip' }
    $step = [regex]::Match($job, '(?ms)^      - name: R236 native DXGI SDK ABI compile-only\n(?<body>.*?)(?=^      - name: |\z)')
    if (-not $step.Success) { throw 'R236_NATIVE_GATE_MISSING dxgi-step' }
    $body = $step.Groups['body'].Value
    $prefix = '(?s)^        shell: pwsh\n        run: \|\n          \$ErrorActionPreference = ''Stop''\n          \$r236Results = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r236-dxgi-budget\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE -SelfTestOnly\)\n'
    if ($body -cnotmatch $prefix) { throw 'R236_NATIVE_GATE_MISSING dxgi-command' }
    if ($body -cmatch '(?m)^        (if|continue-on-error):') { throw 'R236_NATIVE_GATE_MISSING dxgi-skip' }
    foreach ($line in @(
        '          if ($LASTEXITCODE -ne 0) { throw ''R236_SDK_CONTRACT_FAILED'' }',
        '          foreach ($marker in @(',
        '              ''R236_SDK_STRUCT_CONTRACT_PASS fields=4 bytes=32 groups=0,1'',',
        '              ''R236_BAD_ARGUMENT_NEGATIVE_PASS exit=2'',',
        '              ''R236_CI_COMPILE_ONLY_PASS'',',
        '              ''R236_OWNED_SCRATCH_CLEANED''',
        '            if ($r236Results -cnotcontains $marker) { throw (''R236_MARKER_MISSING '' + $marker) }',
        '          Write-Output ''R236_NATIVE_SDK_COMPILE_ONLY_CI_PASS'''
    )) {
        if (-not $body.Contains($line)) { throw ('R236_NATIVE_GATE_MISSING dxgi-marker ' + $line) }
    }
}
if ($SelfTest) {
    $cases = @(
        @('README.md', $null),
        @('docs/ENGINEERING-TIMELINE.md', $null),
        @('tests/source-policy.ps1', $null),
        @('GAME/title.xvd', 'PRIVATE_OR_GENERATED_TREE'),
        @('target/release/neptune.exe', 'PRIVATE_OR_GENERATED_TREE'),
        @('crates/victory-formats/src/bcpack-tables.bin', 'BCPACK_TABLE'),
        @('build/output.rpf', 'BINARY_OR_SECRET_FORMAT'),
        @('docs/example.png', 'BINARY_OR_SECRET_FORMAT'),
        @('.env', 'ENV_FILE'),
        @('docs/../private.txt', 'TRAVERSAL')
    )
    foreach ($case in $cases) {
        $got = Get-ForbiddenReason $case[0]
        if ($got -cne $case[1]) {
            throw ('R211_POLICY_SELFTEST_MISMATCH ' + $case[0])
        }
    }
    Assert-PlainText ([Text.Encoding]::UTF8.GetBytes('original synthetic text')) 'positive'
    $caught = $false
    try {
        Assert-PlainText ([byte[]]@(0x4d, 0x5a, 0, 0)) 'synthetic-mutant'
    } catch {
        $caught = $_.Exception.Message -like 'R211_EMBEDDED_NUL *'
    }
    if (-not $caught) { throw 'R211_BINARY_MUTANT_ACCEPTED' }
    # R216: remove each material native gate and require fail-closed behavior.
    $nativeFixture = @(
        '  windows-native:'
        '    needs: publication-policy'
        '    runs-on: windows-2022'
        '      - name: Exact native source identity'
        '      - name: Rust format'
        '        run: cargo fmt --all -- --check'
        '      - name: Strict Rust Clippy'
        '        run: cargo clippy --all-targets --locked -- -D warnings'
        '      - name: Native Rust regression tests'
        '        run: cargo test --locked -- --test-threads=1'
        '      - name: Cross-format Git blob SHA-1 and SHA-256'
        '      - name: Native executable build'
        '        run: cargo build --locked'
        '      - name: R228 bounded native import scan'
        '      - name: Native executable positive and negative'
        '      - name: R222 native Windows import TLS differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $observed = @(& $script -RepoRoot $env:GITHUB_WORKSPACE)'
        '      - name: R230 native x64 machine code differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $entryResults = @(& cargo.exe test --locked --offline --test native_entry -- --nocapture --test-threads=1)'
        '      - name: R233 fixed synthetic PE entry differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $mappedResults = @(& cargo.exe test --locked --offline --test mapped_entry -- --nocapture --test-threads=1)'
        '      - name: R234 fixed Win64 synthetic IAT callback differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $bridgeResults = @(& cargo.exe test --locked --offline --test import_bridge -- --nocapture --test-threads=1)'
        '      - name: R235 bounded host work budget differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $budgetResults = @(& cargo.exe test --locked --offline --test work_budget -- --nocapture --test-threads=1)'
        '      - name: R236 native DXGI SDK ABI compile-only'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $r236Results = @(& pwsh -NoProfile -NonInteractive -File ./tests/r236-dxgi-budget.ps1 -RepoRoot $env:GITHUB_WORKSPACE -SelfTestOnly)'
        '          if ($LASTEXITCODE -ne 0) { throw ''R236_SDK_CONTRACT_FAILED'' }'
        '          foreach ($marker in @('
        '              ''R236_SDK_STRUCT_CONTRACT_PASS fields=4 bytes=32 groups=0,1'','
        '              ''R236_BAD_ARGUMENT_NEGATIVE_PASS exit=2'','
        '              ''R236_CI_COMPILE_ONLY_PASS'','
        '              ''R236_OWNED_SCRATCH_CLEANED'''
        '            if ($r236Results -cnotcontains $marker) { throw (''R236_MARKER_MISSING '' + $marker) }'
        '          Write-Output ''R236_NATIVE_SDK_COMPILE_ONLY_CI_PASS'''
    ) -join [Environment]::NewLine
    Assert-NativeCi $nativeFixture
    foreach ($drop in @('    needs: publication-policy', '      - name: Native Rust regression tests', '      - name: Cross-format Git blob SHA-1 and SHA-256', '      - name: R228 bounded native import scan', '      - name: Native executable positive and negative', '      - name: R222 native Windows import TLS differential', '          $observed = @(& $script -RepoRoot $env:GITHUB_WORKSPACE)', '      - name: R230 native x64 machine code differential', '          $entryResults = @(& cargo.exe test --locked --offline --test native_entry -- --nocapture --test-threads=1)', '      - name: R233 fixed synthetic PE entry differential', '          $mappedResults = @(& cargo.exe test --locked --offline --test mapped_entry -- --nocapture --test-threads=1)', '      - name: R234 fixed Win64 synthetic IAT callback differential', '          $bridgeResults = @(& cargo.exe test --locked --offline --test import_bridge -- --nocapture --test-threads=1)', '      - name: R235 bounded host work budget differential', '          $budgetResults = @(& cargo.exe test --locked --offline --test work_budget -- --nocapture --test-threads=1)')) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $_.Exception.Message -like 'R211_NATIVE_CI_INCOMPLETE *' }
        if (-not $caught) { throw ('R216_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    # R235 - mutate the original full synthetic native job; expect rejection.
    $cargoCommands = @(
        '        run: cargo fmt --all -- --check'
        '        run: cargo clippy --all-targets --locked -- -D warnings'
        '        run: cargo test --locked -- --test-threads=1'
        '        run: cargo build --locked'
    )
    foreach ($command in $cargoCommands) {
        if (-not $nativeFixture.Contains($command)) { throw ('R235_NOOP_FIXTURE_MISSING ' + $command) }
        $mutant = $nativeFixture.Replace($command, "        run: Write-Output 'R235_NOOP'")
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R235_CARGO_NOOP_ACCEPTED ' + $command) }
    }
    Write-Output 'R235_CARGO_NOOP_MUTANTS_REJECTED cases=4'
    $skipCases = @(
        $nativeFixture.Replace('    runs-on: windows-2022', "    runs-on: windows-2022`n    if: false")
        $nativeFixture.Replace('    runs-on: windows-2022', "    runs-on: windows-2022`n    continue-on-error: true")
        $nativeFixture.Replace('      - name: Native Rust regression tests', "      - name: Native Rust regression tests`n        if: false")
        $nativeFixture.Replace('      - name: Rust format', "      - name: Rust format`n        continue-on-error: true")
        $nativeFixture.Replace('      - name: R222 native Windows import TLS differential', "      - name: R222 native Windows import TLS differential`n        if: false")
    )
    foreach ($mutant in $skipCases) {
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw 'R235_NATIVE_SKIP_ACCEPTED' }
    }
    Write-Output 'R235_SKIP_CONTROL_MUTANTS_REJECTED cases=5'
    $shadow = $nativeFixture.Replace('  windows-native:', "  shadow-native:`n    if: false")
    $shadow += "`n  windows-native:`n    needs: publication-policy`n    runs-on: windows-2022`n      - name: Dummy`n        run: Write-Output 'NOOP'"
    $caught = $false
    try { Assert-NativeCi $shadow } catch { $caught = $true }
    if (-not $caught) { throw 'R235_SHADOW_JOB_ACCEPTED' }
    Write-Output 'R235_SHADOW_NATIVE_JOB_REJECTED cases=1'
    $commands = @(
        '          $observed = @(& $script -RepoRoot $env:GITHUB_WORKSPACE)'
        '          $entryResults = @(& cargo.exe test --locked --offline --test native_entry -- --nocapture --test-threads=1)'
        '          $mappedResults = @(& cargo.exe test --locked --offline --test mapped_entry -- --nocapture --test-threads=1)'
        '          $bridgeResults = @(& cargo.exe test --locked --offline --test import_bridge -- --nocapture --test-threads=1)'
        '          $budgetResults = @(& cargo.exe test --locked --offline --test work_budget -- --nocapture --test-threads=1)'
    )
    foreach ($command in $commands) {
        if (-not $nativeFixture.Contains($command)) { throw ('R235_STEP_COMMAND_FIXTURE_MISSING ' + $command) }
        $mutant = $nativeFixture.Replace($command, '')
        $mutant = $mutant.Replace('      - name: Rust format', ($command + "`n      - name: Rust format"))
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R235_WRONG_STEP_COMMAND_ACCEPTED ' + $command) }
    }
    Write-Output 'R235_CROSS_STEP_COMMAND_MUTANTS_REJECTED cases=5'
    Write-Output 'R235_CI_BINDING_NEGATIVES_PASS cases=15'
    Write-Output 'R230_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=9'
    Write-Output 'R233_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=11'
    Write-Output 'R234_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=13'
    $r236Cmd = '          $r236Results = @(& pwsh -NoProfile -NonInteractive -File ./tests/r236-dxgi-budget.ps1 -RepoRoot $env:GITHUB_WORKSPACE -SelfTestOnly)'
    $r236Mutants = @(
        $nativeFixture.Replace('      - name: R236 native DXGI SDK ABI compile-only', '      - name: R236 removed'),
        $nativeFixture.Replace($r236Cmd, '          Write-Output NOOP'),
        $nativeFixture.Replace('      - name: R236 native DXGI SDK ABI compile-only', '      - name: R236 native DXGI SDK ABI compile-only' + [Environment]::NewLine + '        if: false'),
        $nativeFixture.Replace('      - name: R236 native DXGI SDK ABI compile-only', '      - name: R236 native DXGI SDK ABI compile-only' + [Environment]::NewLine + '        continue-on-error: true'),
        $nativeFixture.Replace('            if ($r236Results -cnotcontains $marker) { throw (''R236_MARKER_MISSING '' + $marker) }', '            Write-Output NOOP')
    )
    $r236Rejections = @(
        'R236_NATIVE_GATE_MISSING dxgi-step',
        'R236_NATIVE_GATE_MISSING dxgi-command',
        'R235_NATIVE_CI_SKIPPED_OR_ADVISORY',
        'R235_NATIVE_CI_SKIPPED_OR_ADVISORY',
        'R236_NATIVE_GATE_MISSING dxgi-marker *'
    )
    for ($i = 0; $i -lt $r236Mutants.Count; $i++) {
        $observed = ''
        try { Assert-NativeCi $r236Mutants[$i] } catch { $observed = $_.Exception.Message }
        if ($observed -notlike $r236Rejections[$i]) {
            throw ('R236_CI_FIRST_DIFFERENCE case=' + $i + ' expected=' + $r236Rejections[$i] + ' actual=' + $observed)
        }
    }
    $wrongJob = $nativeFixture.Replace('  windows-native:', '  dormant-native:') + [Environment]::NewLine + '  windows-native:' + [Environment]::NewLine + '    needs: publication-policy' + [Environment]::NewLine + '    runs-on: windows-2022'
    $caught = $false
    try { Assert-NativeCi $wrongJob } catch { $caught = $_.Exception.Message -like 'R211_NATIVE_CI_INCOMPLETE *' -or $_.Exception.Message -like 'R236_NATIVE_GATE_MISSING *' }
    if (-not $caught) { throw 'R236_CI_JOB_SHADOW_ACCEPTED' }
    Write-Output 'R236_NATIVE_CI_NEGATIVES_PASS cases=6'
    Write-Output 'R235_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=15'
    Write-Output 'R211_POLICY_SELFTEST_PASS'
    Write-Output 'R211_RESTRICTED_PATH_NEGATIVES_PASS'
    Write-Output 'R211_BINARY_MUTANT_REJECTED'
    exit 0
}

$root = [IO.Path]::GetFullPath($RepoRoot)
if (-not (Test-Path -LiteralPath (Join-Path $root '.git'))) {
    throw 'R211_NOT_A_GIT_WORKSPACE'
}
foreach ($required in @('LICENSE', 'README.md', 'docs/SOURCE-PROVENANCE-GATE.md', 'docs/ENGINEERING-TIMELINE.md', 'tests/source-policy.ps1', '.github/workflows/ci.yml')) {
    if (-not (Test-Path -LiteralPath (Join-Path $root $required) -PathType Leaf)) {
        throw ('R211_REQUIRED_PATH_MISSING ' + $required)
    }
}
$tracked = @(git.exe -C $root ls-files --stage)
if ($LASTEXITCODE -ne 0) { throw 'R211_GIT_INDEX_READ_FAILED' }
if ($tracked.Count -eq 0) { throw 'R211_EMPTY_GIT_INDEX' }
$checked = 0
foreach ($line in $tracked) {
    if ($line -notmatch '^(100644|100755) ([0-9a-f]{40}|[0-9a-f]{64}) 0\t(.+)$') {
        throw ('R211_UNSUPPORTED_GIT_ENTRY ' + $line)
    }
    $p = $Matches[3]
    if ($p.StartsWith('"')) { throw ('R211_QUOTED_PATH_UNSUPPORTED ' + $p) }
    $reason = Get-ForbiddenReason $p
    if ($null -ne $reason) { throw ('R211_RESTRICTED_TRACKED_PATH ' + $reason + ' ' + $p) }
    $full = Join-Path $root ($p.Replace('/', '\'))
    if (-not (Test-Path -LiteralPath $full -PathType Leaf)) { throw ('R211_INDEX_FILE_MISSING ' + $p) }
    Assert-PlainText ([IO.File]::ReadAllBytes($full)) $p
    $checked++
}
$history = @(git.exe -C $root rev-list --objects --all)
if ($LASTEXITCODE -ne 0) { throw 'R211_GIT_HISTORY_READ_FAILED' }
$pathObjects = 0
foreach ($line in $history) {
    if ($line -match '^(?:[0-9a-f]{40}|[0-9a-f]{64}) (.+)$') {
        $path = $Matches[1]
        if ($path.StartsWith('"')) { throw ('R211_QUOTED_HISTORY_PATH_UNSUPPORTED ' + $path) }
        $reason = Get-ForbiddenReason $path
        if ($null -ne $reason) {
            throw ('R211_RESTRICTED_HISTORY_PATH ' + $reason + ' ' + $path)
        }
        $pathObjects++
    }
}
$license = [IO.File]::ReadAllText((Join-Path $root 'LICENSE'))
if (-not $license.Contains('GNU GENERAL PUBLIC LICENSE') -or -not $license.Contains('Version 3, 29 June 2007')) {
    throw 'R211_LICENSE_FILE_CHANGED'
}
if (Test-Path -LiteralPath (Join-Path $root 'Cargo.toml')) {
    $workflow = [IO.File]::ReadAllText((Join-Path $root '.github/workflows/ci.yml'))
    Assert-NativeCi $workflow
    Write-Output 'R216_RUNTIME_SOURCE_REQUIRES_NATIVE_CI_PASS'
} else {
    Write-Output 'R211_RUNTIME_SOURCE_ABSENT_NATIVE_CI_NOT_TESTED'
}
Write-Output ('R211_TRACKED_TEXT_POLICY_PASS files=' + $checked)
Write-Output ('R211_HISTORY_PATH_INVENTORY_PASS paths=' + $pathObjects)
