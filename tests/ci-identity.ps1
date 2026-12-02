# R214 source identity and negative controls
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][ValidatePattern('^(?:[0-9a-fA-F]{40}|[0-9a-fA-F]{64})$')][string]$ExpectedCommit,
    [Parameter(Mandatory = $true)][ValidatePattern('^\d+\.\d+\.\d+$')][string]$ExpectedRustVersion
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
function Assert-Identity {
    param([string]$ActualCommit, [string]$RequestedCommit, [string]$ActualRust, [string]$RequestedRust, [bool]$Dirty)
    if ($ActualCommit -cne $RequestedCommit) { throw 'R214_SOURCE_SHA_MISMATCH' }
    if ($ActualRust -cne $RequestedRust) { throw 'R214_RUST_TOOLCHAIN_MISMATCH' }
    if ($Dirty) { throw 'R214_DIRTY_WORKTREE' }
}
function Require-Rejection {
    param([scriptblock]$Probe, [string]$Expected)
    $observed = $null
    try { & $Probe } catch { $observed = $_.Exception.Message }
    if ($observed -cne $Expected) {
        throw "R214_NEGATIVE_FAILED expected=$Expected observed=$observed"
    }
}
# R231: the checkout for a pull_request event is GitHub's synthetic merge.
# The second raw commit parent must match the webhook source-head object ID.
function Assert-PrMergeIdentity {
    param([string]$SourceHead, [string[]]$Parents, [int]$OidLength)
    if ($SourceHead.Length -ne $OidLength -or $SourceHead -cnotmatch '^[0-9a-f]+$') {
        throw 'R231_PR_SOURCE_OID_INVALID'
    }
    if ($Parents.Count -ne 2) { throw 'R231_PR_MERGE_PARENT_COUNT' }
    if ($Parents[1] -cne $SourceHead) { throw 'R231_PR_SOURCE_SECOND_PARENT_MISMATCH' }
}
# R272: explicitly bind operator-triggered replay to this repository's main.
# It must not admit arbitrary branches or a similarly named fork.
function Assert-MainDispatchIdentity {
    param([string]$ActualRef, [string]$ActualRepo)
    if ($ActualRef -cne 'refs/heads/main') { throw 'R272_DISPATCH_NON_MAIN_REF' }
    if ($ActualRepo -cne 'NEPTUNEEDER/NEPTUNE') { throw 'R272_DISPATCH_FOREIGN_REPO' }
}
function Assert-CanonicalIndexEol {
    param([string[]]$Lines)
    if ($Lines.Count -eq 0) { throw 'R236_EMPTY_INDEX_EOL_INVENTORY' }
    foreach ($line in $Lines) {
        if ($line -cnotmatch '^i/lf\s+') {
            throw 'R236_NONCANONICAL_INDEX_EOL'
        }
    }
}
$wrong = if ($ExpectedCommit.StartsWith('0')) { '1' + $ExpectedCommit.Substring(1) } else { '0' + $ExpectedCommit.Substring(1) }
Require-Rejection {
    Assert-Identity $wrong $ExpectedCommit $ExpectedRustVersion $ExpectedRustVersion $false
} 'R214_SOURCE_SHA_MISMATCH'
Require-Rejection {
    Assert-Identity $ExpectedCommit $ExpectedCommit '0.0.0' $ExpectedRustVersion $false
} 'R214_RUST_TOOLCHAIN_MISMATCH'
Require-Rejection {
    Assert-Identity $ExpectedCommit $ExpectedCommit $ExpectedRustVersion $ExpectedRustVersion $true
} 'R214_DIRTY_WORKTREE'
# Independent synthetic controls for identity vs temporary PR merge identity.
$prHead = '1' * $ExpectedCommit.Length
$baseHead = '2' * $ExpectedCommit.Length
Assert-PrMergeIdentity $prHead @($baseHead, $prHead) $ExpectedCommit.Length
Require-Rejection {
    Assert-PrMergeIdentity $prHead @($baseHead) $ExpectedCommit.Length
} 'R231_PR_MERGE_PARENT_COUNT'
Require-Rejection {
    Assert-PrMergeIdentity $prHead @($baseHead, $baseHead) $ExpectedCommit.Length
} 'R231_PR_SOURCE_SECOND_PARENT_MISMATCH'
Require-Rejection {
    Assert-PrMergeIdentity 'bad-oid' @($baseHead, $prHead) $ExpectedCommit.Length
} 'R231_PR_SOURCE_OID_INVALID'
Write-Output 'R231_PR_MERGE_NEGATIVES_PASS cases=3'
# Three independent mutations, including a ref prefix lookalike.
Assert-MainDispatchIdentity 'refs/heads/main' 'NEPTUNEEDER/NEPTUNE'
Require-Rejection {
    Assert-MainDispatchIdentity 'refs/heads/feature' 'NEPTUNEEDER/NEPTUNE'
} 'R272_DISPATCH_NON_MAIN_REF'
Require-Rejection {
    Assert-MainDispatchIdentity 'refs/heads/main' 'NEPTUNEEDER/NEPTUNE-fork'
} 'R272_DISPATCH_FOREIGN_REPO'
Require-Rejection {
    Assert-MainDispatchIdentity 'refs/heads/main-replay' 'NEPTUNEEDER/NEPTUNE'
} 'R272_DISPATCH_NON_MAIN_REF'
Write-Output 'R272_DISPATCH_IDENTITY_NEGATIVES_PASS cases=3'
Assert-CanonicalIndexEol @('i/lf    w/lf    attr/text=auto eol=lf  README.md')
Require-Rejection {
    Assert-CanonicalIndexEol @('i/crlf  w/crlf  attr/text=auto eol=lf  README.md')
} 'R236_NONCANONICAL_INDEX_EOL'
Require-Rejection {
    Assert-CanonicalIndexEol @('i/mixed w/mixed attr/text=auto eol=lf  README.md')
} 'R236_NONCANONICAL_INDEX_EOL'
$indexEol = @(& git ls-files --eol)
if ($LASTEXITCODE -ne 0) { throw 'R236_INDEX_EOL_QUERY_FAILED' }
Assert-CanonicalIndexEol $indexEol
Write-Output "R236_CANONICAL_INDEX_EOL_PASS files=$($indexEol.Count) negatives=2"
$sha = (& git rev-parse --verify HEAD | Out-String).Trim()
if ($LASTEXITCODE -ne 0 -or $sha -notmatch '^(?:[a-fA-F0-9]{40}|[a-fA-F0-9]{64})$') { throw 'R214_NO_GIT_HEAD' }
$line = (& rustc --version | Out-String).Trim()
if ($LASTEXITCODE -ne 0 -or $line -notmatch '^rustc (\d+\.\d+\.\d+) \(') { throw 'R214_NO_RUSTC' }
$rust = $Matches[1]
& git diff --quiet HEAD --
if ($LASTEXITCODE -ne 0) { throw 'R214_TRACKED_SOURCE_MODIFIED' }
$unknown = @(& git ls-files --others --exclude-standard)
if ($LASTEXITCODE -ne 0) { throw 'R214_UNTRACKED_QUERY_FAILED' }
Assert-Identity $sha $ExpectedCommit $rust $ExpectedRustVersion ($unknown.Count -ne 0)
Write-Output "R214_CI_IDENTITY_PASS sha=$sha rust=$rust negatives=3/3"
if ($env:GITHUB_EVENT_NAME -ceq 'pull_request') {
    if ([string]::IsNullOrWhiteSpace($env:GITHUB_EVENT_PATH) -or
        -not (Test-Path -LiteralPath $env:GITHUB_EVENT_PATH -PathType Leaf)) {
        throw 'R231_PR_EVENT_FILE_MISSING'
    }
    $event = Get-Content -LiteralPath $env:GITHUB_EVENT_PATH -Raw | ConvertFrom-Json
    if ($null -eq $event -or $null -eq $event.pull_request -or $null -eq $event.pull_request.head) {
        throw 'R231_PR_EVENT_HEAD_MISSING'
    }
    $sourceHead = [string]$event.pull_request.head.sha
    $rawCommit = (& git cat-file -p HEAD | Out-String)
    if ($LASTEXITCODE -ne 0) { throw 'R231_GIT_COMMIT_OBJECT_UNAVAILABLE' }
    # Parse only commit headers. A message may contain text that looks like a parent header.
    $header = ($rawCommit -split "\r?\n\r?\n", 2)[0]
    $parents = @([regex]::Matches($header, '(?m)^parent ([0-9a-f]{40}|[0-9a-f]{64})\r?$') |
        ForEach-Object { $_.Groups[1].Value })
    Assert-PrMergeIdentity $sourceHead $parents $sha.Length
    Write-Output "R231_PR_MERGE_SOURCE_BINDING_PASS merge=$sha source=$sourceHead parents=2"
} elseif ($env:GITHUB_EVENT_NAME -ceq 'push') {
    Write-Output "R231_PUSH_CHECKOUT_IDENTITY_PASS source=$sha"
} elseif ($env:GITHUB_EVENT_NAME -ceq 'workflow_dispatch') {
    # Assert-Identity has already tied this checkout to GITHUB_SHA.
    # The action must also originate from the exact canonical main ref.
    Assert-MainDispatchIdentity $env:GITHUB_REF $env:GITHUB_REPOSITORY
    Write-Output "R272_MAIN_DISPATCH_SOURCE_BINDING_PASS source=$sha ref=$env:GITHUB_REF repo=$env:GITHUB_REPOSITORY"
} elseif ($env:GITHUB_ACTIONS -ceq 'true') {
    throw 'R231_UNSUPPORTED_CI_EVENT'
} else {
    Write-Output 'R231_CI_EVENT_BINDING_NOT_TESTED local_context'
}
