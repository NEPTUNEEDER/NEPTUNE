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
        '(?m)^          \$bridgeResults = @\(& cargo\.exe test --locked --offline --test import_bridge -- --nocapture --test-threads=1\)$'
    )
    foreach ($pattern in $required) {
        if ($Workflow -cnotmatch $pattern) { throw ('R211_NATIVE_CI_INCOMPLETE ' + $pattern) }
    }
    # R235: command ownership is restricted to the actual Windows job and one
    # named, non-advisory step. Other jobs/steps cannot satisfy this contract.
    $native = [regex]::Match($Workflow, '(?ms)^  windows-native:\n(?<body>.*?)(?=^  [A-Za-z0-9_.-]+:\n|\z)')
    if (-not $native.Success) { throw 'R235_NATIVE_CI_INCOMPLETE native-job' }
    $nativeBody = $native.Groups['body'].Value
    foreach ($requiredNative in @('(?m)^    needs: publication-policy$', '(?m)^    runs-on: windows-2022$')) {
        if ($nativeBody -cnotmatch $requiredNative) { throw 'R235_NATIVE_CI_INCOMPLETE native-configuration' }
    }
    if ($nativeBody -cmatch '(?m)^    (if|continue-on-error):') { throw 'R235_NATIVE_CI_INCOMPLETE native-skip' }
    $step = [regex]::Match($nativeBody, '(?ms)^      - name: R235 bounded residency admission and fence lifetime\n(?<body>.*?)(?=^      - name: |\z)')
    if (-not $step.Success) { throw 'R235_NATIVE_CI_INCOMPLETE residency-step' }
    $body = $step.Groups['body'].Value
    if ($body -cmatch '(?m)^        (if|continue-on-error):') { throw 'R235_NATIVE_CI_INCOMPLETE step-skip' }
    $prefix = '(?s)^        shell: pwsh\n        run: \|\n          \$ErrorActionPreference = ''Stop''\n          \$residencyResults = @\(& cargo\.exe test --locked --offline --test residency -- --nocapture --test-threads=1\)\n'
    if ($body -cnotmatch $prefix) { throw 'R235_NATIVE_CI_INCOMPLETE invocation-binding' }
    foreach ($expected in @(
        '          if ($LASTEXITCODE -ne 0) { throw ''R235_RESIDENCY_TEST_FAILED'' }',
        '          foreach ($marker in @(',
        '              ''R235_BOUNDED_ADMISSION_PASS'',',
        '              ''R235_FENCE_LIFETIME_PASS'',',
        '              ''R235_STRESS_ACCOUNTING_PASS cycles=20000''',
        '              throw (''R235_REQUIRED_MARKER_MISSING '' + $marker)',
        '          Write-Output ''R235_BOUNDED_RESIDENCY_CI_PASS'''
    )) {
        if (-not $body.Contains($expected)) { throw ('R235_NATIVE_CI_INCOMPLETE marker-gate ' + $expected) }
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
        '      - name: Strict Rust Clippy'
        '      - name: Native Rust regression tests'
        '      - name: Cross-format Git blob SHA-1 and SHA-256'
        '      - name: Native executable build'
        '      - name: R228 bounded native import scan'
        '      - name: Native executable positive and negative'
        '      - name: R222 native Windows import TLS differential'
        '          $observed = @(& $script -RepoRoot $env:GITHUB_WORKSPACE)'
        '      - name: R230 native x64 machine code differential'
        '          $entryResults = @(& cargo.exe test --locked --offline --test native_entry -- --nocapture --test-threads=1)'
        '      - name: R233 fixed synthetic PE entry differential'
        '          $mappedResults = @(& cargo.exe test --locked --offline --test mapped_entry -- --nocapture --test-threads=1)'
        '      - name: R234 fixed Win64 synthetic IAT callback differential'
        '          $bridgeResults = @(& cargo.exe test --locked --offline --test import_bridge -- --nocapture --test-threads=1)'
        '      - name: R235 bounded residency admission and fence lifetime'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $residencyResults = @(& cargo.exe test --locked --offline --test residency -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0) { throw ''R235_RESIDENCY_TEST_FAILED'' }'
        '          foreach ($marker in @('
        '              ''R235_BOUNDED_ADMISSION_PASS'','
        '              ''R235_FENCE_LIFETIME_PASS'','
        '              ''R235_STRESS_ACCOUNTING_PASS cycles=20000'''
        '              throw (''R235_REQUIRED_MARKER_MISSING '' + $marker)'
        '          Write-Output ''R235_BOUNDED_RESIDENCY_CI_PASS'''
    ) -join [Environment]::NewLine
    Assert-NativeCi $nativeFixture
    foreach ($drop in @('    needs: publication-policy', '      - name: Native Rust regression tests', '      - name: Cross-format Git blob SHA-1 and SHA-256', '      - name: R228 bounded native import scan', '      - name: Native executable positive and negative', '      - name: R222 native Windows import TLS differential', '          $observed = @(& $script -RepoRoot $env:GITHUB_WORKSPACE)', '      - name: R230 native x64 machine code differential', '          $entryResults = @(& cargo.exe test --locked --offline --test native_entry -- --nocapture --test-threads=1)', '      - name: R233 fixed synthetic PE entry differential', '          $mappedResults = @(& cargo.exe test --locked --offline --test mapped_entry -- --nocapture --test-threads=1)', '      - name: R234 fixed Win64 synthetic IAT callback differential', '          $bridgeResults = @(& cargo.exe test --locked --offline --test import_bridge -- --nocapture --test-threads=1)')) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $_.Exception.Message -like 'R211_NATIVE_CI_INCOMPLETE *' }
        if (-not $caught) { throw ('R216_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    Write-Output 'R230_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=9'
    Write-Output 'R233_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=11'
    foreach ($replace in @(
        @('      - name: R235 bounded residency admission and fence lifetime', '      - name: R235 ignored fixture'),
        @('          $residencyResults = @(& cargo.exe test --locked --offline --test residency -- --nocapture --test-threads=1)', '          Write-Output NOOP'),
        @('        shell: pwsh', '        if: false'),
        @('        shell: pwsh', '        continue-on-error: true')
    )) {
        $mutant = $nativeFixture.Replace($replace[0], $replace[1])
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $_.Exception.Message -like 'R235_NATIVE_CI_INCOMPLETE *' }
        if (-not $caught) { throw ('R235_NATIVE_MUTANT_ACCEPTED ' + $replace[0]) }
    }
    $command = '          $residencyResults = @(& cargo.exe test --locked --offline --test residency -- --nocapture --test-threads=1)'
    $bridge = '          $bridgeResults = @(& cargo.exe test --locked --offline --test import_bridge -- --nocapture --test-threads=1)'
    $wrongStep = $nativeFixture.Replace($command, '')
    $wrongStep = $wrongStep.Replace($bridge, $bridge + [Environment]::NewLine + $command)
    $caught = $false
    try { Assert-NativeCi $wrongStep } catch { $caught = $_.Exception.Message -like 'R235_NATIVE_CI_INCOMPLETE *' }
    if (-not $caught) { throw 'R235_WRONG_STEP_ACCEPTED' }
    $wrongJob = $nativeFixture.Replace('  windows-native:', '  ignored-native:') + [Environment]::NewLine + (@('  windows-native:', '    runs-on: windows-2022', '    needs: publication-policy') -join [Environment]::NewLine)
    $caught = $false
    try { Assert-NativeCi $wrongJob } catch { $caught = $_.Exception.Message -like 'R235_NATIVE_CI_INCOMPLETE *' }
    if (-not $caught) { throw 'R235_JOB_SHADOW_ACCEPTED' }
    $mutant = $nativeFixture.Replace('              throw (''R235_REQUIRED_MARKER_MISSING '' + $marker)', '              Write-Output SKIP')
    $caught = $false
    try { Assert-NativeCi $mutant } catch { $caught = $_.Exception.Message -like 'R235_NATIVE_CI_INCOMPLETE *' }
    if (-not $caught) { throw 'R235_MARKER_CHECK_MUTANT_ACCEPTED' }
    Write-Output 'R235_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=7'
    Write-Output 'R234_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=13'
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
