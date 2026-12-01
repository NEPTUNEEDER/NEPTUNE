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
        '(?m)^      - name: Native executable positive and negative    )
    foreach ($pattern in $required) {
        if ($Workflow -cnotmatch $pattern) { throw ('R211_NATIVE_CI_INCOMPLETE ' + $pattern) }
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
        '      - name: Native executable positive and negative'
        '      - name: R222 native Windows import TLS differential'
        '          $observed = @(& $script -RepoRoot $env:GITHUB_WORKSPACE)'
    ) -join [Environment]::NewLine
    Assert-NativeCi $nativeFixture
    foreach ($drop in @('    needs: publication-policy', '      - name: Native Rust regression tests', '      - name: Cross-format Git blob SHA-1 and SHA-256', '      - name: Native executable positive and negative', '      - name: R222 native Windows import TLS differential', '          $observed = @(& $script -RepoRoot $env:GITHUB_WORKSPACE)')) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $_.Exception.Message -like 'R211_NATIVE_CI_INCOMPLETE *' }
        if (-not $caught) { throw ('R216_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    Write-Output 'R227_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=6'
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
,
        '(?m)^      - name: R222 native Windows import TLS differential    )
    foreach ($pattern in $required) {
        if ($Workflow -cnotmatch $pattern) { throw ('R211_NATIVE_CI_INCOMPLETE ' + $pattern) }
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
        '      - name: Native executable positive and negative'
        '      - name: R222 native Windows import TLS differential'
        '          $observed = @(& $script -RepoRoot $env:GITHUB_WORKSPACE)'
    ) -join [Environment]::NewLine
    Assert-NativeCi $nativeFixture
    foreach ($drop in @('    needs: publication-policy', '      - name: Native Rust regression tests', '      - name: Cross-format Git blob SHA-1 and SHA-256', '      - name: Native executable positive and negative', '      - name: R222 native Windows import TLS differential', '          $observed = @(& $script -RepoRoot $env:GITHUB_WORKSPACE)')) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $_.Exception.Message -like 'R211_NATIVE_CI_INCOMPLETE *' }
        if (-not $caught) { throw ('R216_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    Write-Output 'R227_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=6'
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
,
        '(?m)^          \$observed = @\(& \$script -RepoRoot \$env:GITHUB_WORKSPACE\)    )
    foreach ($pattern in $required) {
        if ($Workflow -cnotmatch $pattern) { throw ('R211_NATIVE_CI_INCOMPLETE ' + $pattern) }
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
        '      - name: Native executable positive and negative'
        '      - name: R222 native Windows import TLS differential'
        '          $observed = @(& $script -RepoRoot $env:GITHUB_WORKSPACE)'
    ) -join [Environment]::NewLine
    Assert-NativeCi $nativeFixture
    foreach ($drop in @('    needs: publication-policy', '      - name: Native Rust regression tests', '      - name: Cross-format Git blob SHA-1 and SHA-256', '      - name: Native executable positive and negative', '      - name: R222 native Windows import TLS differential', '          $observed = @(& $script -RepoRoot $env:GITHUB_WORKSPACE)')) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $_.Exception.Message -like 'R211_NATIVE_CI_INCOMPLETE *' }
        if (-not $caught) { throw ('R216_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    Write-Output 'R227_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=6'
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

    )
    foreach ($pattern in $required) {
        if ($Workflow -cnotmatch $pattern) { throw ('R211_NATIVE_CI_INCOMPLETE ' + $pattern) }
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
        '      - name: Native executable positive and negative'
        '      - name: R222 native Windows import TLS differential'
        '          $observed = @(& $script -RepoRoot $env:GITHUB_WORKSPACE)'
    ) -join [Environment]::NewLine
    Assert-NativeCi $nativeFixture
    foreach ($drop in @('    needs: publication-policy', '      - name: Native Rust regression tests', '      - name: Cross-format Git blob SHA-1 and SHA-256', '      - name: Native executable positive and negative', '      - name: R222 native Windows import TLS differential', '          $observed = @(& $script -RepoRoot $env:GITHUB_WORKSPACE)')) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $_.Exception.Message -like 'R211_NATIVE_CI_INCOMPLETE *' }
        if (-not $caught) { throw ('R216_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    Write-Output 'R227_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=6'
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
