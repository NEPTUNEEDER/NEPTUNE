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
# R232: Git text eol=crlf requires an LF-normalized repository blob.
# A CRLF index blob makes a clean Windows checkout appear modified.
$scriptIndexEol = @(git.exe -C $RepoRoot ls-files --eol -- tests/source-policy.ps1)
if ($LASTEXITCODE -ne 0 -or $scriptIndexEol.Count -ne 1) {
    throw 'R232_SCRIPT_INDEX_EOL_UNAVAILABLE'
}
if ($scriptIndexEol[0] -cnotmatch '^i/lf\s') {
    throw ('R232_SCRIPT_INDEX_NOT_LF ' + $scriptIndexEol[0])
}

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
    # Reject disabled or advisory native job and step gates.
    $nativeJob = [regex]::Match($Workflow, '(?ms)^  windows-native:\n.*?(?=^  [A-Za-z][A-Za-z0-9_-]*:|\z)')
    if ($nativeJob.Success -and $nativeJob.Value -cmatch '(?m)^ {4}(?:if|continue-on-error):|^ {8}(?:if|continue-on-error):') {
        throw 'R229_UNSAFE_NATIVE_CI_CONTROL native job or step'
    }
    # Static fail-closed contract. Execution is checked by a separate required CI job.
    $required = @(
        '(?m)^  windows-native:$',
        '(?m)^    needs: publication-policy$'
        '(?m)^    runs-on: windows-2022$'
        '(?m)^      - name: Exact native source identity$'
        '(?m)^      - name: Rust format\n        run: cargo fmt --all -- --check$'
        '(?m)^      - name: Strict Rust Clippy\n        run: cargo clippy --all-targets --locked -- -D warnings$'
        '(?m)^      - name: Native Rust regression tests\n        run: cargo test --locked -- --test-threads=1$'
        '(?m)^      - name: Cross-format Git blob SHA-1 and SHA-256$'
        '(?m)^      - name: Native executable build\n        run: cargo build --locked$'
        '(?m)^      - name: R228 bounded native import scan$'
        '(?m)^      - name: Native executable positive and negative$',
        '(?m)^      - name: R222 native Windows import TLS differential$',
        '(?m)^          \$observed = @\(& \$script -RepoRoot \$env:GITHUB_WORKSPACE\)$',
        '(?m)^      - name: R230 native x64 machine code differential$',
        '(?m)^          \$entryResults = @\(& cargo\.exe test --locked --offline --test native_entry -- --nocapture --test-threads=1\)$',
        '(?m)^      - name: R233 fixed synthetic PE entry differential$',
        '(?m)^          \$mappedResults = @\(& cargo\.exe test --locked --offline --test mapped_entry -- --nocapture --test-threads=1\)$'
    )
    foreach ($pattern in $required) {
        if (-not $nativeJob.Success -or $nativeJob.Value -cnotmatch $pattern) { throw ('R211_NATIVE_CI_INCOMPLETE ' + $pattern) }
    }
    # R234: the mapped PE command must be in the R233 run block, not elsewhere in the job.
    $r233Step = '(?m)^      - name: R233 fixed synthetic PE entry differential\n        shell: pwsh\n        run: \|\n          \$ErrorActionPreference = ''Stop''\n          \$mappedResults = @\(& cargo\.exe test --locked --offline --test mapped_entry -- --nocapture --test-threads=1\)$'
    if (-not $nativeJob.Success -or $nativeJob.Value -cnotmatch $r233Step) { throw ('R211_NATIVE_CI_INCOMPLETE ' + $r233Step) }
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
        '          $observed = @(& $script -RepoRoot $env:GITHUB_WORKSPACE)'
        '      - name: R230 native x64 machine code differential'
        '          $entryResults = @(& cargo.exe test --locked --offline --test native_entry -- --nocapture --test-threads=1)'
        '      - name: R233 fixed synthetic PE entry differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $mappedResults = @(& cargo.exe test --locked --offline --test mapped_entry -- --nocapture --test-threads=1)'
    ) -join [Environment]::NewLine
    Assert-NativeCi $nativeFixture
    foreach ($drop in @('    needs: publication-policy', '      - name: Native Rust regression tests', '      - name: Cross-format Git blob SHA-1 and SHA-256', '      - name: R228 bounded native import scan', '      - name: Native executable positive and negative', '      - name: R222 native Windows import TLS differential', '          $observed = @(& $script -RepoRoot $env:GITHUB_WORKSPACE)', '      - name: R230 native x64 machine code differential', '          $entryResults = @(& cargo.exe test --locked --offline --test native_entry -- --nocapture --test-threads=1)', '      - name: R233 fixed synthetic PE entry differential', '          $mappedResults = @(& cargo.exe test --locked --offline --test mapped_entry -- --nocapture --test-threads=1)')) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $_.Exception.Message -like 'R211_NATIVE_CI_INCOMPLETE *' }
        if (-not $caught) { throw ('R216_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    # R229: a green step name must not hide a no-op command or skip control.
    $actualWorkflow = [IO.File]::ReadAllText((Join-Path $PSScriptRoot '..\.github\workflows\ci.yml')).Replace("`r`n", "`n")
    Assert-NativeCi $actualWorkflow
    $noopCases = @(
        '        run: cargo fmt --all -- --check',
        '        run: cargo clippy --all-targets --locked -- -D warnings',
        '        run: cargo test --locked -- --test-threads=1',
        '        run: cargo build --locked'
    )
    foreach ($original in $noopCases) {
        if (-not $actualWorkflow.Contains($original)) { throw ('R229_MISSING_NOOP_FIXTURE ' + $original) }
        $mutant = $actualWorkflow.Replace($original, "        run: Write-Output 'R229_NOOP'")
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $_.Exception.Message -like 'R211_NATIVE_CI_INCOMPLETE *' }
        if (-not $caught) { throw ('R229_NOOP_ACCEPTED ' + $original) }
    }
    $softenCases = @(
        @('STEP_SKIP', '        run: cargo test --locked -- --test-threads=1', '        if: false'),
        @('STEP_IGNORE', '        run: cargo test --locked -- --test-threads=1', '        continue-on-error: true'),
        @('JOB_SKIP', '    runs-on: windows-2022', '    if: false'),
        @('JOB_IGNORE', '    runs-on: windows-2022', '    continue-on-error: true'),
        @('R222_SKIP', '      - name: R222 native Windows import TLS differential', '        if: false')
    )
    foreach ($case in $softenCases) {
        if (-not $actualWorkflow.Contains($case[1])) { throw ('R229_MISSING_SOFTEN_FIXTURE ' + $case[0]) }
        $mutant = $actualWorkflow.Replace($case[1], $case[1] + "`n" + $case[2])
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $_.Exception.Message -like 'R229_UNSAFE_NATIVE_CI_CONTROL *' }
        if (-not $caught) { throw ('R229_SOFTEN_ACCEPTED ' + $case[0]) }
    }
    # R230: prove that mandatory steps execute in windows-native, not a disabled decoy.
    if (-not $actualWorkflow.Contains("  windows-native:`n")) { throw 'R230_NATIVE_JOB_ANCHOR_MISSING' }
    $shadowed = $actualWorkflow.Replace("  windows-native:`n", "  windows-probe:`n    if: false`n")
    $shadowed += "`n  windows-native:`n    needs: publication-policy`n    runs-on: windows-2022`n    steps:`n      - name: Dummy native job`n        run: Write-Output noop`n"
    $caught = $false
    try { Assert-NativeCi $shadowed } catch { $caught = $_.Exception.Message -like 'R211_NATIVE_CI_INCOMPLETE *' }
    if (-not $caught) { throw 'R230_NATIVE_JOB_SHADOW_ACCEPTED' }
    # R234 RED: R233 command moved into R230's run block must not satisfy R233 gate.
    $r233Command = '          $mappedResults = @(& cargo.exe test --locked --offline --test mapped_entry -- --nocapture --test-threads=1)'
    $r230Command = '          $entryResults = @(& cargo.exe test --locked --offline --test native_entry -- --nocapture --test-threads=1)'
    if (-not $actualWorkflow.Contains($r233Command) -or -not $actualWorkflow.Contains($r230Command)) { throw 'R234_NATIVE_FIXTURE_MISSING' }
    $wrongStep = $actualWorkflow.Replace($r233Command, '')
    $wrongStep = $wrongStep.Replace($r230Command, $r230Command + "`n" + $r233Command)
    $caught = $false
    try { Assert-NativeCi $wrongStep } catch { $caught = $_.Exception.Message -like 'R211_NATIVE_CI_INCOMPLETE *' }
    if (-not $caught) { throw 'R234_R233_WRONG_STEP_ACCEPTED' }
    Write-Output 'R234_R233_WRONG_STEP_REJECTED cases=1'
    Write-Output 'R230_NATIVE_JOB_SHADOW_REJECTED cases=1'
    Write-Output 'R229_NATIVE_COMMAND_NOOP_NEGATIVES_PASS cases=4'
    Write-Output 'R229_NATIVE_SKIP_AND_IGNORE_NEGATIVES_PASS cases=5'
    Write-Output 'R230_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=9'
    Write-Output 'R233_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=11'
    Write-Output 'R227_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=7'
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
