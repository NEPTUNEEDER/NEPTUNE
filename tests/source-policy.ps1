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
    # R277: one root event map only; later duplicate on: must not shadow
    # the checked push and pull_request triggers at YAML parse time.
    if ([regex]::Matches($Workflow, '(?m)^on:$').Count -ne 1) {
        throw 'R277_ON_BLOCK_REQUIRED'
    }
    # R275: required PR status contexts cannot be satisfied by manual runs.
    # Refuse disabled, moved or mistargeted main push/PR event triggers.
    foreach ($trigger in @('push', 'pull_request')) {
        $pattern = '(?m)^  ' + $trigger + ':\n    branches: \[main\]$'
        if ([regex]::Matches($Workflow, $pattern).Count -ne 1) {
            throw 'R275_DEFAULT_BRANCH_EVENT_REQUIRED'
        }
    }
    # R271: keep one operator-triggered exact-main replay entry point.
    if ([regex]::Matches($Workflow, '(?m)^  workflow_dispatch:$').Count -ne 1) {
        throw 'R271_EXACT_MAIN_DISPATCH_REQUIRED'
    }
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
        '(?m)^      - name: R297 GPU trace replay negative contract
        '(?m)^          \$probe = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r257-victory-live\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$'
        '(?m)^      - name: R264 public API-set loader first-gap differential$'
        '(?m)^          \$apiSetProbe = @\(& cargo\.exe test --locked --offline --test import_contracts r264_ -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R263 bounded first-gap host export name differential$'
        '(?m)^          \$hostProbe = @\(& cargo\.exe test --locked --offline --test import_contracts r26 -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R261 bounded live DXGI telemetry differential$'
        '(?m)^          \$live = @\(& cargo\.exe test --locked --offline --test r256_gpu_fence_trace r261_ -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R262 sparse PE image header-only native differential$'
        '(?m)^          \$sparse = @\(& cargo\.exe test --locked --offline --test sparse_layout -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R264 Windows sparse virtual memory ownership differential$'
        '(?m)^          \$vm = @\(& cargo\.exe test --locked --offline --test sparse_vm -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R266 sparse PE raw-byte Win32 read-only differential$'
        '(?m)^          \$rawPages = @\(& cargo\.exe test --locked --offline --test sparse_raw_pages -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R268 exact PE Win64 six-argument indirect IAT differential$'
        '(?m)^          \$sixArgs = @\(& cargo\.exe test --locked --offline --test six_arg_import -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R269 fixed PE owned Win64 thread IAT differential$'
        '(?m)^          \$ownedThread = @\(& cargo\.exe test --locked --offline --test owned_thread_import -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R269 native GPU failure witness differential$'
        '(?m)^          \$fault = @\(& cargo\.exe test --locked --offline --test r256_gpu_fence_trace r269_native_gpu_failure_cannot_hide_behind_complete_success_receipt -- --exact --nocapture --test-threads=1\)$'
        '(?m)^      - name: R258 bounded WER fail-fast signature differential$'
        '(?m)^      - name: R260 bounded x64 minidump and CLI differential$'
        '(?m)^          \$wer = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r258-wer-crash\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$'
        '(?m)^      - name: R255 source-bound import contract audit differential$'
        '(?m)^          \$audit = @\(& cargo\.exe test --locked --offline --test import_contracts -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R255 first-uncovered import-coordinate differential$'
        '(?m)^          \$uncovered = @\(& cargo\.exe test --locked --offline --test import_symbols r255_first_non_candidate_location_is_redacted_and_never_admits_guest_code -- --exact --nocapture --test-threads=1\)$'
        '(?m)^      - name: R253 first-hop redacted import coverage differential$'
        '(?m)^          \$firstHop = @\(& cargo\.exe test --locked --offline --test import_symbols r253_first_hop_coverage_is_redacted_and_never_admits_guest_execution -- --exact --nocapture --test-threads=1\)$'
        '(?m)^      - name: R250 native Win64 virtual unwind and SDK layout oracle$',
        '(?m)^          \$layout = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r250-win64-context-layout\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$',
        '(?m)^          \$native = @\(& cargo\.exe test --locked --offline --test import_bridge r250_cli_reconstructs_native_prolog_body_and_epilog -- --nocapture --test-threads=1\)$',
        '(?m)^  windows-native:$',
        '(?m)^    needs: publication-policy$'
        '(?m)^    runs-on: windows-2022$'
        '(?m)^      - name: Exact native source identity$'
        '(?m)^      - name: Rust format$'
        '(?m)^      - name: Strict Rust Clippy$'
        '(?m)^      - name: Native Rust regression tests$'
        '(?m)^      - name: Cross-format Git blob SHA-1 and SHA-256$'
        '(?m)^      - name: Native executable build$'
        '(?m)^      - name: R285 source-bound native metadata CLI admission$'
        '(?m)^          \$coverage = @\(& \$exe coverage \$exe\)$'
        '(?m)^          \$triage = @\(& \$exe triage \$exe\)$'
        '(?m)^          Write-Output ''R285_NATIVE_CLI_SOURCE_BOUNDARY_PASS positives=2 negatives=1''$'
        '(?m)^      - name: R288 fail-closed owner admission mutation negative$'
        '(?m)^          pwsh -NoProfile -NonInteractive -File \./tests/r288-owner-title-admission\.ps1$'
        '(?m)^          if \(\$LASTEXITCODE -ne 0\) \{ throw ''R288_OWNER_ADMISSION_MUTATION_FAILED'' \}$'
        '(?m)^          Write-Output ''R288_OWNER_ADMISSION_MUTATION_CI_PASS''$'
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
        '(?m)^          \$budgetResults = @\(& cargo\.exe test --locked --offline --test work_budget -- --nocapture --test-threads=1\)$',
        '(?m)^      - name: R236 native DXGI budget ABI selftest$',
        '(?m)^          \$observedDxgi = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r236-dxgi-budget\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$',
        '(?m)^      - name: R237 changing DXGI budget admission differential$',
        '(?m)^          \$dynamicResults = @\(& cargo\.exe test --locked --offline --test dxgi_admission -- --nocapture --test-threads=1\)$',
        '(?m)^      - name: R240 native D3D12 copy fence selftest$',
        '(?m)^          \$d3d12Results = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r240-d3d12-lifetime\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$',
        '(?m)^      - name: R271 DXIL source-keyed precompile cache differential$',
        '(?m)^          \$cacheResults = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r271-precompile-cache\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$',
        '(?m)^      - name: R259 native DXIL compute selftest$',
        '(?m)^          \$computeResults = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r259-dxil-compute\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$'
    )
    foreach ($pattern in $required) {
        if ($nativeJob.Value -cnotmatch $pattern) { throw ('R211_NATIVE_CI_INCOMPLETE ' + $pattern) }
    }
    # The four cargo gates must run the exact commands, not an inert step name.
    foreach ($gate in @(
        @{ Name = 'Rust format'; Run = 'cargo fmt --all -- --check' }
        @{ Name = 'Strict Rust Clippy'; Run = 'cargo clippy --workspace --all-targets --locked -- -D warnings' }
        @{ Name = 'Native Rust regression tests'; Run = 'cargo test --workspace --locked -- --test-threads=1' }
        @{ Name = 'Native executable build'; Run = 'cargo build --workspace --locked' }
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
        @{ Name = 'R236 native DXGI budget ABI selftest'; Run = '          $observedDxgi = @(& pwsh -NoProfile -NonInteractive -File ./tests/r236-dxgi-budget.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R237 changing DXGI budget admission differential'; Run = '          $dynamicResults = @(& cargo.exe test --locked --offline --test dxgi_admission -- --nocapture --test-threads=1)' }
        @{ Name = 'R240 native D3D12 copy fence selftest'; Run = '          $d3d12Results = @(& pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R271 DXIL source-keyed precompile cache differential'; Run = '          $cacheResults = @(& pwsh -NoProfile -NonInteractive -File ./tests/r271-precompile-cache.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R259 native DXIL compute selftest'; Run = '          $computeResults = @(& pwsh -NoProfile -NonInteractive -File ./tests/r259-dxil-compute.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R250 native Win64 virtual unwind and SDK layout oracle'; Run = '          $layout = @(& pwsh -NoProfile -NonInteractive -File ./tests/r250-win64-context-layout.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R250 native Win64 virtual unwind and SDK layout oracle'; Run = '          $native = @(& cargo.exe test --locked --offline --test import_bridge r250_cli_reconstructs_native_prolog_body_and_epilog -- --nocapture --test-threads=1)' }
        @{ Name = 'R253 first-hop redacted import coverage differential'; Run = '          $firstHop = @(& cargo.exe test --locked --offline --test import_symbols r253_first_hop_coverage_is_redacted_and_never_admits_guest_execution -- --exact --nocapture --test-threads=1)' }
        @{ Name = 'R255 first-uncovered import-coordinate differential'; Run = '          $uncovered = @(& cargo.exe test --locked --offline --test import_symbols r255_first_non_candidate_location_is_redacted_and_never_admits_guest_code -- --exact --nocapture --test-threads=1)' }
        @{ Name = 'R255 source-bound import contract audit differential'; Run = '          $audit = @(& cargo.exe test --locked --offline --test import_contracts -- --nocapture --test-threads=1)' }
        @{ Name = 'R257 read-only external runtime observer selftest'; Run = '          $probe = @(& pwsh -NoProfile -NonInteractive -File ./tests/r257-victory-live.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R264 public API-set loader first-gap differential'; Run = '          $apiSetProbe = @(& cargo.exe test --locked --offline --test import_contracts r264_ -- --nocapture --test-threads=1)' }
        @{ Name = 'R263 bounded first-gap host export name differential'; Run = '          $hostProbe = @(& cargo.exe test --locked --offline --test import_contracts r26 -- --nocapture --test-threads=1)' }
        @{ Name = 'R261 bounded live DXGI telemetry differential'; Run = '          $live = @(& cargo.exe test --locked --offline --test r256_gpu_fence_trace r261_ -- --nocapture --test-threads=1)' }
        @{ Name = 'R262 sparse PE image header-only native differential'; Run = '          $sparse = @(& cargo.exe test --locked --offline --test sparse_layout -- --nocapture --test-threads=1)' }
        @{ Name = 'R264 Windows sparse virtual memory ownership differential'; Run = '          $vm = @(& cargo.exe test --locked --offline --test sparse_vm -- --nocapture --test-threads=1)' }
        @{ Name = 'R266 sparse PE raw-byte Win32 read-only differential'; Run = '          $rawPages = @(& cargo.exe test --locked --offline --test sparse_raw_pages -- --nocapture --test-threads=1)' }
        @{ Name = 'R268 exact PE Win64 six-argument indirect IAT differential'; Run = '          $sixArgs = @(& cargo.exe test --locked --offline --test six_arg_import -- --nocapture --test-threads=1)' }
        @{ Name = 'R269 fixed PE owned Win64 thread IAT differential'; Run = '          $ownedThread = @(& cargo.exe test --locked --offline --test owned_thread_import -- --nocapture --test-threads=1)' }
        @{ Name = 'R269 native GPU failure witness differential'; Run = '          $fault = @(& cargo.exe test --locked --offline --test r256_gpu_fence_trace r269_native_gpu_failure_cannot_hide_behind_complete_success_receipt -- --exact --nocapture --test-threads=1)' }
        @{ Name = 'R258 bounded WER fail-fast signature differential'; Run = '          $wer = @(& pwsh -NoProfile -NonInteractive -File ./tests/r258-wer-crash.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R260 bounded x64 minidump and CLI differential'; Run = '          $dump = @(& cargo.exe test --locked --offline --test minidump_fault -- --nocapture --test-threads=1)' }
    )) {
        $stepPattern = '(?ms)^      - name: ' + [regex]::Escape($gate.Name) + '\n.*?(?=^      - name:|\z)'
        $step = [regex]::Match($nativeJob.Value, $stepPattern)
        $runPattern = '(?m)^      - name: ' + [regex]::Escape($gate.Name) + '\n        shell: pwsh\n        run: \|\n          \$ErrorActionPreference = ''Stop''$'
        $commandPattern = '(?m)^' + [regex]::Escape($gate.Run) + '$'
        if (-not $step.Success -or $step.Value -cnotmatch $runPattern -or $step.Value -cnotmatch $commandPattern) {
            throw ('R235_NATIVE_STEP_COMMAND_MISPLACED ' + $gate.Name)
        }
        # R242: parse the actual PowerShell run block, not YAML text. A required
        # command being present does not imply it will execute before an exit.
        $marker = "        run: |`n"
        $markerAt = $step.Value.IndexOf($marker, [StringComparison]::Ordinal)
        if ($markerAt -lt 0) { throw ('R242_NATIVE_RUN_BLOCK_MISSING ' + $gate.Name) }
        $payload = $step.Value.Substring($markerAt + $marker.Length)
        $body = [System.Collections.Generic.List[string]]::new()
        foreach ($line in ($payload -split "`n")) {
            if ($line.StartsWith('          ')) {
                [void]$body.Add($line.Substring(10))
            } elseif ([string]::IsNullOrWhiteSpace($line)) {
                [void]$body.Add('')
            } else {
                break # A dedented YAML comment or next property ends the script.
            }
        }
        $tokens = $null
        $parseErrors = $null
        $scriptAst = [System.Management.Automation.Language.Parser]::ParseInput(
            ($body -join "`n"), [ref]$tokens, [ref]$parseErrors)
        if (@($parseErrors).Count -ne 0) {
            throw ('R242_NATIVE_RUN_SCRIPT_UNPARSEABLE ' + $gate.Name + ' reason=' +
                   (@($parseErrors | ForEach-Object { $_.Message }) -join ' | '))
        }
        $transfers = @($scriptAst.FindAll({
            param($node)
            ($node -is [System.Management.Automation.Language.ExitStatementAst]) -or
            ($node -is [System.Management.Automation.Language.ReturnStatementAst])
        }, $true))
        if ($transfers.Count -ne 0) {
            throw ('R242_NATIVE_SCRIPT_EARLY_SUCCESS ' + $gate.Name +
                   ' line=' + $transfers[0].Extent.StartLineNumber)
        }
        # R246: bare break/continue may end a PowerShell step with exit 0.
        # Reject such control transfers, including nested scriptblocks, in
        # these required native CI steps before checking direct command shape.
        $earlyTransfers = @($scriptAst.FindAll({
            param($node)
            ($node -is [System.Management.Automation.Language.BreakStatementAst]) -or
            ($node -is [System.Management.Automation.Language.ContinueStatementAst])
        }, $true))
        if ($earlyTransfers.Count -ne 0) {
            throw ('R246_NATIVE_SCRIPT_EARLY_TRANSFER ' + $gate.Name +
                   ' line=' + $earlyTransfers[0].Extent.StartLineNumber)
        }
        # R271: a top-level native exit + four exact test witnesses must
        # fail closed before reporting a shader precompile success.
        if ($gate.Name -ceq 'R271 DXIL source-keyed precompile cache differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                $_.Extent.Text.Contains('R271_PRECOMPILE_NATIVE_CI_FAILED')
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R271_PRECOMPILE_NATIVE_CI_FAILED')) {
                throw 'R271_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            foreach ($token in @('$LASTEXITCODE', '$cacheResults', '-cnotcontains',
                'R271_DXIL_PRECOMPILE_HIT_MISS_PASS cases=2',
                'R271_DXIL_PRECOMPILE_NO_REWRITE_PASS',
                'R271_DXIL_PRECOMPILE_INVALIDATION_PASS cases=3',
                'R271_DXIL_PRECOMPILE_NEGATIVES_PASS cases=4',
                'R272_SOURCE_PREPROCESSOR_NEGATIVES_PASS cases=2',
                'R279_DXIL_FORGED_DIGEST_MAGIC_NEGATIVE_PASS cases=1',
                'R280_DXBC_CONTAINER_SIZE_NEGATIVE_PASS cases=1',
                'R284_DXBC_PART_BOUNDS_NEGATIVES_PASS cases=2',
                'R285_DXBC_PART_SPAN_NEGATIVES_PASS cases=2',
                'R271_OWNED_TEST_SCRATCH_CLEANED')) {
                if (-not $condition.Contains($token)) {
                    throw ('R271_NATIVE_CI_GUARD_MISSING ' + $token)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R271_PRECOMPILE_NATIVE_CI_PASS'$") {
                throw 'R271_NATIVE_CI_SUCCESS_WITNESS_MISSING'
            }
        }
        # R244: a matching YAML source line is not an executable command.
        # The invocation must be one direct statement of this step's script.
        # Reject unreachable if/function bodies and text inside here-strings.
        $directCalls = @($scriptAst.EndBlock.Statements | Where-Object {
            ($_ -is [System.Management.Automation.Language.AssignmentStatementAst]) -and
            ($_.Extent.Text.Trim() -ceq $gate.Run.Trim())
        })
        if ($directCalls.Count -ne 1) {
            throw ('R244_NATIVE_REQUIRED_COMMAND_NOT_TOPLEVEL ' + $gate.Name)
        }
        if ($gate.Name -ceq 'R253 first-hop redacted import coverage differential') {
            $marker = 'R253_FIRST_HOP_REDACTED_CANDIDATE_PASS positives=1 negatives=2'
            $conditions = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains($marker))
            })
            if ($conditions.Count -ne 1 -or
                -not $conditions[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -or
                -not $conditions[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -or
                $conditions[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $conditions[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $conditions[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R253_NATIVE_FIRST_HOP_ORACLE_FAILED')) {
                throw 'R253_NATIVE_WITNESS_NOT_FAIL_CLOSED'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R253_FIRST_HOP_NATIVE_CI_PASS'$") {
                throw 'R253_NATIVE_SUCCESS_MARKER_MISSING'
            }
        }
        # R257 external process observer: CI must execute synthetic tests.
        # Missing child test or its witness is a failure, not advisory output.
        if ($gate.Name -ceq 'R257 read-only external runtime observer selftest') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R257_OBSERVER_CI_SELFTEST_FAILED'))
            })
            if ($guards.Count -ne 1 -or
                $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                -not ($guards[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('$probe') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R257_NATIVE_OBSERVER_CONTRACT_PASS cases=5')) -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R257_OBSERVER_CI_NOT_FAIL_CLOSED'
            }
        }
        if ($gate.Name -ceq 'R255 first-uncovered import-coordinate differential') {
            $marker = 'R255_FIRST_NON_CANDIDATE_DIFFERENTIAL_PASS cases=5'
            $conditions = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains($marker))
            })
            if ($conditions.Count -ne 1 -or
                -not $conditions[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -or
                -not $conditions[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -or
                $conditions[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $conditions[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $conditions[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R255_NATIVE_FIRST_DIFFERENCE_FAILED')) {
                throw 'R255_NATIVE_WITNESS_NOT_FAIL_CLOSED'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R255_FIRST_UNCOVERED_NATIVE_CI_PASS'$") {
                throw 'R255_NATIVE_SUCCESS_MARKER_MISSING'
            }
        }
        # R258: WER parser uses synthetic input only. Require a checked,
        # top-level child-process exit and the exact bounded report witness.
        if ($gate.Name -ceq 'R258 bounded WER fail-fast signature differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R258_WER_CI_DIFFERENTIAL_FAILED'))
            })
            if ($guards.Count -ne 1 -or
                $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                -not ($guards[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('$wer') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R258_NATIVE_WER_CONTRACT_PASS cases=9')) -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R258_WER_NATIVE_CI_NOT_FAIL_CLOSED'
            }
        }
        # R261: the actual native Rust test must emit two assertions and
        # its failure must be a top-level throw, not advisory stdout.
        if ($gate.Name -ceq 'R261 bounded live DXGI telemetry differential') {
            $conditions = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R261_GPU_LIVE_CI_FAILED'))
            })
            if ($conditions.Count -ne 1 -or
                $conditions[0].Clauses.Count -ne 1 -or
                $null -ne $conditions[0].ElseClause -or
                -not ($conditions[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -and
                      $conditions[0].Clauses[0].Item1.Extent.Text.Contains('$live') -and
                      $conditions[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $conditions[0].Clauses[0].Item1.Extent.Text.Contains('R261_LIVE_DXGI_FIELDS_REJECTED cases=4') -and
                      $conditions[0].Clauses[0].Item1.Extent.Text.Contains('R261_LIVE_OVERBUDGET_ALLOWED cases=1')) -or
                $conditions[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $conditions[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R261_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R261_GPU_LIVE_NATIVE_CI_PASS'$") {
                throw 'R261_NATIVE_SUCCESS_MARKER_MISSING'
            }
        }
        # R264: public API-set lookup is advisory only. Require actual native
        # execution, exact witnesses and a top-level fail-closed throw.
        if ($gate.Name -ceq 'R264 public API-set loader first-gap differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R264_APISET_NATIVE_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R264_APISET_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            foreach ($requiredToken in @('$LASTEXITCODE', '$apiSetProbe', '-notlike',
                'R264_SINGLE_SCAN_FIRST_GAP_PASS',
                'R264_APISET_LOADER_NAME_ONLY_PASS',
                'R264_V110_PUBLIC_APISET_LOADER_PASS',
                'R264_APISET_CASE_MODULE_ORDINAL_NEGATIVES_PASS cases=4',
                'R264_CORRUPT_IAT_NO_PARTIAL_OBSERVATION_PASS')) {
                if (-not $condition.Contains($requiredToken)) {
                    throw ('R264_APISET_NATIVE_CI_GUARD_MISSING ' + $requiredToken)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R264_APISET_NATIVE_CI_PASS'$") {
                throw 'R264_APISET_NATIVE_CI_SUCCESS_MARKER_MISSING'
            }
        }
        # R263: required native host-name probe must actually execute, fail on
        # child nonzero or any missing positive/negative witness, and throw.
        if ($gate.Name -ceq 'R263 bounded first-gap host export name differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R263_HOST_NAME_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R263_NATIVE_HOST_NAME_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            foreach ($requiredToken in @('$LASTEXITCODE', '$hostProbe', '-notlike',
                'R263_PUBLIC_HOST_NAME_ONLY_PASS',
                'R263_WRONG_CASE_MODULE_ORDINAL_REJECTED cases=3',
                'R263_LATE_CORRUPT_IAT_NO_RECEIPT_PASS',
                'R264_SINGLE_VALIDATED_IMPORT_PASS',
                'R264_LATE_INVALID_IAT_NO_ADVISORY_PASS')) {
                if (-not $condition.Contains($requiredToken)) {
                    throw ('R263_NATIVE_HOST_NAME_GUARD_MISSING ' + $requiredToken)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R263_FIRST_GAP_HOST_NAME_CI_PASS'$") {
                throw 'R263_NATIVE_HOST_NAME_SUCCESS_MARKER_MISSING'
            }
        }
        # R260: checked native x64 synthetic dump/CLI test must execute.
        # Validate an enabled top-level native child exit and all three
        # independent witness markers; YAML text alone is insufficient.
        if ($gate.Name -ceq 'R260 bounded x64 minidump and CLI differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R260_MINIDUMP_CI_DIFFERENTIAL_FAILED'))
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R260_MINIDUMP_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            foreach ($requiredMarker in @('$LASTEXITCODE', '$dump', '-notlike',
                'R260_MINIDUMP_SYNTHETIC_PASS cases=9 negatives=8',
                'R260_MINIDUMP_CLI_ROUNDTRIP_PASS',
                'R260_MINIDUMP_CLI_BAD_MAGIC_REJECTED_PASS')) {
                if (-not $condition.Contains($requiredMarker)) {
                    throw ('R260_MINIDUMP_NATIVE_GUARD_MISSING ' + $requiredMarker)
                }
            }
        }
        # R266: source-bind native raw-page materialization to four exact
        # hardware-executed witnesses and a top-level failure guard.
        if ($gate.Name -ceq 'R266 sparse PE raw-byte Win32 read-only differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R266_NATIVE_RAW_PAGE_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or
                $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                -not ($guards[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('$rawPages') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R266_RAW_PAGE_ORACLE_PASS reserved=201326592 committed=12288 pages=3 guest_executed=0') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R266_FILE_METADATA_NEGATIVES_PASS cases=5') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R266_PAGE_PRECOMMIT_NEGATIVES_PASS cases=7') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R266_PAGE_COPY_RELEASE_PASS cycles=64 guest_executed=0')) -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R266_NATIVE_RAW_PAGE_CI_FAILED')) {
                throw 'R266_NATIVE_RAW_PAGE_CI_NOT_FAIL_CLOSED'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R266_NATIVE_RAW_PAGE_CI_PASS cases=4'$") {
                throw 'R266_NATIVE_RAW_PAGE_CI_WITNESS_MISSING'
            }
        }
        # R268: machine-code Win64 six-argument native execution must be
        # top-level, exit-checked and bound to all three independent witnesses.
        if ($gate.Name -ceq 'R268 exact PE Win64 six-argument indirect IAT differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R268_SIX_ARG_NATIVE_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R268_SIX_ARG_NATIVE_CI_FAILED')) {
                throw 'R268_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            # Exact harness lines, not wildcard substrings: cases=100 must
            # never satisfy a cases=10 witness on a green cargo invocation.
            foreach ($requiredMarker in @(
                '$LASTEXITCODE -ne 0',
                '($sixArgs -cnotcontains ''test r268_six_win64_arguments_survive_indirect_iat_call ... R268_SIX_ARG_IAT_NATIVE_PASS cases=10'')',
                '($sixArgs -cnotcontains ''test r268_nonallowlisted_machine_and_import_mutations_are_rejected ... R268_SIX_ARG_MUTANTS_REJECTED cases=12'')',
                '($sixArgs -cnotcontains ''test r268_repeat_native_wx_iat_and_unwind_lifetimes ... R268_SIX_ARG_LIFETIME_PASS iterations=32'')'
            )) {
                if (-not $condition.Contains($requiredMarker)) {
                    throw ('R269_NATIVE_CI_EXACT_WITNESS_MISSING ' + $requiredMarker)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R268_SIX_ARG_CI_PASS cases=3'$") {
                throw 'R268_NATIVE_CI_SUCCESS_MARKER_MISSING'
            }
        }
        # R269: enforce exit and all three witnesses on the same top-level
        # failing branch, not merely a positive marker in a log comment.
        if ($gate.Name -ceq 'R269 fixed PE owned Win64 thread IAT differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R269_OWNED_THREAD_IAT_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R269_OWNED_THREAD_IAT_CI_FAILED')) {
                throw 'R269_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            foreach ($marker in @(
                '$LASTEXITCODE', '$ownedThread', '-notlike',
                'R269_GUEST_IAT_OWNED_THREAD_PASS cases=4',
                'R269_GUEST_IAT_NEGATIVES_PASS cases=15',
                'R269_GUEST_IAT_THREAD_LIFETIME_PASS iterations=32'
            )) {
                if (-not $condition.Contains($marker)) {
                    throw ('R269_NATIVE_CI_REQUIRED_MARKER_MISSING ' + $marker)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R269_OWNED_THREAD_IAT_NATIVE_CI_PASS cases=3'$") {
                throw 'R269_NATIVE_CI_SUCCESS_MARKER_MISSING'
            }
        }
        # R269: native GPU fault evidence must be a top-level, fail-closed
        # test with an exit check and its exact negative witness.
        if ($gate.Name -ceq 'R269 native GPU failure witness differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R269_NATIVE_GPU_FAULT_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R269_NATIVE_GPU_FAULT_CI_FAILED')) {
                throw 'R269_NATIVE_GPU_FAULT_CI_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            foreach ($token in @('$LASTEXITCODE', '$fault', '-notlike',
                'R269_GPU_FAULT_WITNESS_NEGATIVES_PASS cases=10')) {
                if (-not $condition.Contains($token)) {
                    throw ('R269_GPU_FAULT_CI_GUARD_MISSING ' + $token)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R269_NATIVE_GPU_FAULT_CI_PASS'$") {
                throw 'R269_GPU_FAULT_CI_WITNESS_MISSING'
            }
        }
        # R264: source-bind all four native OS page-state witnesses to an
        # actual top-level guard that throws on native failure or missing output.
        if ($gate.Name -ceq 'R264 Windows sparse virtual memory ownership differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R264_SPARSE_VM_NATIVE_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or
                $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                -not ($guards[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('$vm') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R264_VIRTUAL_RESERVE_SELECTIVE_COMMIT_PASS reserved=201326592 committed=8192') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R264_PRECOMMIT_FAIL_CLOSED_PASS negatives=7') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R264_MALFORMED_RESERVATION_REJECTED cases=5') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R264_RELEASE_CYCLES_PASS cycles=32 guest_executed=0')) -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R264_SPARSE_VM_NATIVE_CI_FAILED')) {
                throw 'R264_SPARSE_VM_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R264_SPARSE_VM_NATIVE_CI_PASS cases=4'$") {
                throw 'R264_SPARSE_VM_SUCCESS_MARKER_MISSING'
            }
        }
        # R262: the native Rust executable test must run and report four
        # unique observations before a source-bound CI success witness.
        if ($gate.Name -ceq 'R262 sparse PE image header-only native differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R262_SPARSE_NATIVE_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or
                $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                -not ($guards[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('$sparse') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R262_LARGE_LAYOUT_CLI_PASS') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R262_SPARSE_NEGATIVES_PASS cases=7') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R262_HEADER_ONLY_PLAN_PASS file_virtual=1073741824 header_read_limit=2048') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R262_REORDERED_NONOVERLAP_PASS')) -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R262_SPARSE_NATIVE_CI_FAILED')) {
                throw 'R262_SPARSE_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R262_SPARSE_NATIVE_CI_PASS cases=4'$") {
                throw 'R262_SPARSE_SUCCESS_MARKER_MISSING'
            }
        }
        # R255: audit witnesses must come from one directly executed test,
        # with nonzero native exit or absent result causing a top-level throw.
        if ($gate.Name -ceq 'R255 source-bound import contract audit differential') {
            $r255Markers = @(
                'R253_CONTRACT_FIRST_GAP_CLI_PASS'
                'R253_LATE_INVALID_ORDINAL_NO_PARTIAL_RECEIPT_PASS'
                'R253_DLL_CASE_AND_SYMBOL_CASE_DIFFERENTIAL_PASS'
                'R253_MALFORMED_IAT_NO_PARTIAL_RECEIPT_PASS'
                'R253_SHARED_PARSER_DIFFERENTIAL_PASS positives=2 negatives=2'
                'R256_APISET_BOOST_FIRST_IMPORT_PASS'
                'R256_APISET_CASE_VERSION_DIFFERENTIAL_PASS'
                'R256_ALL_KNOWN_APISET_STILL_NO_BOOT_PASS'
                'R256_APISET_ORDINAL_NO_INFERRED_NAME_PASS'
                'R256_APISET_LATE_INVALID_NO_PARTIAL_REPORT_PASS'
                'R257_APISET_PID_TID_SHARED_FIRST_HOP_PASS'
                'R257_APISET_PID_TID_NEGATIVES_PASS'
            )
            $assignments = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.AssignmentStatementAst]) -and
                ($_.Left.Extent.Text -ceq '$r255ExpectedMarkers')
            })
            if ($assignments.Count -ne 1) { throw 'R255_MARKER_SET_NOT_TOPLEVEL' }
            foreach ($marker in $r255Markers) {
                if (-not $assignments[0].Extent.Text.Contains("'" + $marker + "'")) {
                    throw ('R255_REQUIRED_MARKER_MISSING ' + $marker)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R256_APISET_TYPED_CONTRACT_CI_PASS cases=5'$") {
                throw 'R256_NATIVE_SUCCESS_MARKER_MISSING'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R257_APISET_PID_TID_CI_PASS cases=2'$") {
                throw 'R257_NATIVE_SUCCESS_MARKER_MISSING'
            }
            $nativeExit = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R255_IMPORT_CONTRACT_NATIVE_TEST_FAILED'))
            })
            if ($nativeExit.Count -ne 1 -or
                $nativeExit[0].Clauses.Count -ne 1 -or
                $null -ne $nativeExit[0].ElseClause -or
                $nativeExit[0].Clauses[0].Item1.Extent.Text -cnotmatch '\$LASTEXITCODE\s+-ne\s+0' -or
                $nativeExit[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $nativeExit[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R255_NATIVE_EXIT_NOT_FAIL_CLOSED'
            }
            $loops = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.ForEachStatementAst]) -and
                ($_.Extent.Text.Contains('foreach ($marker in $r255ExpectedMarkers)'))
            })
            if ($loops.Count -ne 1 -or $loops[0].Body.Statements.Count -ne 1 -or
                $loops[0].Body.Statements[0] -isnot [System.Management.Automation.Language.IfStatementAst]) {
                throw 'R255_MARKER_LOOP_NOT_TOPLEVEL'
            }
            $markerIf = $loops[0].Body.Statements[0]
            if ($markerIf.Clauses.Count -ne 1 -or
                $null -ne $markerIf.ElseClause -or
                -not ($markerIf.Clauses[0].Item1.Extent.Text.Contains('$audit') -and
                      $markerIf.Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $markerIf.Clauses[0].Item1.Extent.Text.Contains('$marker')) -or
                $markerIf.Clauses[0].Item2.Statements.Count -ne 1 -or
                $markerIf.Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $markerIf.Clauses[0].Item2.Statements[0].Extent.Text.Contains('R255_IMPORT_CONTRACT_WITNESS_MISSING')) {
                throw 'R255_MARKER_MISSING_NOT_FAIL_CLOSED'
            }
        }
        # R252: the R250 marker check must run at the top level of the
        # exact R234 native Windows step, after the real integration command.
        if ($gate.Name -ceq 'R234 fixed Win64 synthetic IAT callback differential') {
            $r250Markers = @(
                'R250_TWO_IMPORT_WIN64_ABI_PASS cases=6'
                'R250_TWO_IMPORT_MUTANTS_REJECTED cases=15'
                'R250_CLI_TWO_IMPORT_PASS positives=6 negatives=5'
                'R250_WIN32_HOST_IAT_NATIVE_PASS'
                'R250_HOST_IMPORT_MUTANTS_REJECTED cases=8'
                'R250_WIN32_HOST_IAT_CLI_PASS positives=1 negatives=2'
                'R250_NAMED_PID_HOST_ABI_PASS cases=6 negatives=8'
                'R250_CLI_PID_HOST_IAT_PASS positives=4 negatives=4'
            )
            $assignments = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.AssignmentStatementAst]) -and
                ($_.Left.Extent.Text -ceq '$r250ExpectedMarkers')
            })
            if ($assignments.Count -ne 1) {
                throw 'R252_R250_MARKER_ASSIGNMENT_NOT_TOPLEVEL'
            }
            foreach ($marker in $r250Markers) {
                if (-not $assignments[0].Extent.Text.Contains("'" + $marker + "'")) {
                    throw ('R252_R250_MARKER_MISSING ' + $marker)
                }
            }
            $loops = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.ForEachStatementAst]) -and
                ($_.Extent.Text.Contains('foreach ($marker in $r250ExpectedMarkers)')) -and
                ($_.Extent.Text.Contains('$bridgeResults')) -and
                ($_.Extent.Text.Contains('R250_REQUIRED_MARKER_MISSING'))
            })
            if ($loops.Count -ne 1) {
                throw 'R252_R250_ASSERTION_NOT_TOPLEVEL'
            }
            $loopBody = @($loops[0].Body.Statements)
            if ($loopBody.Count -ne 1 -or
                $loopBody[0] -isnot [System.Management.Automation.Language.IfStatementAst]) {
                throw 'R252_R250_IF_CHECK_NOT_DIRECT'
            }
            $ifAst = $loopBody[0]
            if ($ifAst.Clauses.Count -ne 1 -or $null -ne $ifAst.ElseClause) {
                throw 'R252_R250_IF_BRANCH_CHANGED'
            }
            $condition = $ifAst.Clauses[0].Item1.Extent.Text
            if (-not ($condition.Contains('$bridgeResults') -and
                      $condition.Contains('-notlike') -and
                      $condition.Contains('$marker'))) {
                throw 'R252_R250_CONDITION_CHANGED'
            }
            $ifBody = @($ifAst.Clauses[0].Item2.Statements)
            if ($ifBody.Count -ne 1 -or
                $ifBody[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $ifBody[0].Extent.Text.Contains('R250_REQUIRED_MARKER_MISSING')) {
                throw 'R252_R250_THROW_MISSING'
            }

            # R259: two new native execution witnesses must be produced by
            # the direct R234 bridge command and asserted in its own script.
            $r259Required = @(
                'R259_APISET_NATIVE_TWO_IMPORT_PASS'
                'R259_APISET_NEGATIVE_PASS mutants=7 oversized=1'
                'R259_APISET_LIFETIMES_PASS serial=256 parallel=256'
            )
            $r259Sets = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.AssignmentStatementAst]) -and
                ($_.Left.Extent.Text -ceq '$r259ExpectedMarkers')
            })
            if ($r259Sets.Count -ne 1) { throw 'R259_MARKER_ASSIGNMENT_NOT_TOPLEVEL' }
            foreach ($marker in $r259Required) {
                if (-not $r259Sets[0].Extent.Text.Contains("'" + $marker + "'")) {
                    throw ('R259_REQUIRED_MARKER_NOT_IN_SET ' + $marker)
                }
            }
            $r259Loops = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.ForEachStatementAst]) -and
                ($_.Extent.Text.Contains('foreach ($marker in $r259ExpectedMarkers)'))
            })
            if ($r259Loops.Count -ne 1 -or
                $r259Loops[0].Body.Statements.Count -ne 1 -or
                $r259Loops[0].Body.Statements[0] -isnot [System.Management.Automation.Language.IfStatementAst]) {
                throw 'R259_REQUIRED_LOOP_NOT_TOPLEVEL'
            }
            $r259If = $r259Loops[0].Body.Statements[0]
            if ($r259If.Clauses.Count -ne 1 -or $null -ne $r259If.ElseClause -or
                -not ($r259If.Clauses[0].Item1.Extent.Text.Contains('$bridgeResults') -and
                      $r259If.Clauses[0].Item1.Extent.Text.Contains('$marker') -and
                      $r259If.Clauses[0].Item1.Extent.Text.Contains('-notlike')) -or
                $r259If.Clauses[0].Item2.Statements.Count -ne 1 -or
                $r259If.Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $r259If.Clauses[0].Item2.Statements[0].Extent.Text.Contains('R259_REQUIRED_MARKER_MISSING')) {
                throw 'R259_MARKER_GATE_NOT_FAIL_CLOSED'
            }
            $r259Success = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_.Extent.Text.Trim() -ceq "Write-Output 'R259_APISET_NATIVE_CI_PASS cases=3'")
            })
            if ($r259Success.Count -ne 1) { throw 'R259_SUCCESS_WITNESS_NOT_TOPLEVEL' }
        }
    }
    # R244 must be checked in the same enabled R240 native compile/run step.
    $fenceStep = [regex]::Match($nativeJob.Value, '(?ms)^      - name: R240 native D3D12 copy fence selftest\n.*?(?=^      - name:|\z)')
    $fenceMarker = '              ''R244_FAIL_CLOSED_DIFFERENTIAL_PASS negatives=4 positive=1'','
    if (-not $fenceStep.Success -or -not @($fenceStep.Value.Split([char]10) | Where-Object { $_ -ceq $fenceMarker }).Count) {
        throw 'R244_FAIL_CLOSED_MARKER_NOT_BOUND_TO_NATIVE_GATE'
    }
    $r250Step = [regex]::Match($nativeJob.Value, '(?ms)^      - name: R250 native Win64 virtual unwind and SDK layout oracle\n.*?(?=^      - name:|\z)')
    if (-not $r250Step.Success -or
        $r250Step.Value -cnotmatch "(?m)^          Write-Output 'R250_NATIVE_UNWIND_CI_PASS'$") {
        throw 'R250_NATIVE_WITNESS_NOT_BOUND_TO_STEP'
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
        'on:'
        '  push:'
        '    branches: [main]'
        '  pull_request:'
        '    branches: [main]'
        '  workflow_dispatch:'
        '  windows-native:'
        '    needs: publication-policy'
        '    runs-on: windows-2022'
        '      - name: Exact native source identity'
        '      - name: Rust format'
        '        run: cargo fmt --all -- --check'
        '      - name: Strict Rust Clippy'
        '        run: cargo clippy --workspace --all-targets --locked -- -D warnings'
        '      - name: Native Rust regression tests'
        '        run: cargo test --workspace --locked -- --test-threads=1'
        '      - name: Cross-format Git blob SHA-1 and SHA-256'
        '      - name: Native executable build'
        '        run: cargo build --workspace --locked'
        '      - name: R285 source-bound native metadata CLI admission'
        '        shell: pwsh'
        '        run: |'
        '          $coverage = @(& $exe coverage $exe)'
        '          $triage = @(& $exe triage $exe)'
        '          Write-Output ''R285_NATIVE_CLI_SOURCE_BOUNDARY_PASS positives=2 negatives=1'''
        '      - name: R288 fail-closed owner admission mutation negative'
        '        shell: pwsh'
        '        run: |'
        '          pwsh -NoProfile -NonInteractive -File ./tests/r288-owner-title-admission.ps1'
        '          if ($LASTEXITCODE -ne 0) { throw ''R288_OWNER_ADMISSION_MUTATION_FAILED'' }'
        '          Write-Output ''R288_OWNER_ADMISSION_MUTATION_CI_PASS'''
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
        '          $r250ExpectedMarkers = @('
        '              ''R250_TWO_IMPORT_WIN64_ABI_PASS cases=6'','
        '              ''R250_TWO_IMPORT_MUTANTS_REJECTED cases=15'','
        '              ''R250_CLI_TWO_IMPORT_PASS positives=6 negatives=5'','
        '              ''R250_WIN32_HOST_IAT_NATIVE_PASS'','
        '              ''R250_HOST_IMPORT_MUTANTS_REJECTED cases=8'','
        '              ''R250_WIN32_HOST_IAT_CLI_PASS positives=1 negatives=2'','
        '              ''R250_NAMED_PID_HOST_ABI_PASS cases=6 negatives=8'','
        '              ''R250_CLI_PID_HOST_IAT_PASS positives=4 negatives=4'''
        '          )'
        '          foreach ($marker in $r250ExpectedMarkers) {'
        '            if (($bridgeResults -join "`n") -notlike (''*'' + $marker + ''*'')) {'
        '              throw (''R250_REQUIRED_MARKER_MISSING '' + $marker)'
        '            }'
        '          }'
        '          $r259ExpectedMarkers = @('
        '              ''R259_APISET_NATIVE_TWO_IMPORT_PASS'','
        '              ''R259_APISET_NEGATIVE_PASS mutants=7 oversized=1'','
        '              ''R259_APISET_LIFETIMES_PASS serial=256 parallel=256'''
        '          )'
        '          foreach ($marker in $r259ExpectedMarkers) {'
        '            if (($bridgeResults -join [Environment]::NewLine) -notlike (''*'' + $marker + ''*'')) {'
        '              throw (''R259_REQUIRED_MARKER_MISSING '' + $marker)'
        '            }'
        '          }'
        '          Write-Output ''R259_APISET_NATIVE_CI_PASS cases=3'''
        '      - name: R235 bounded host work budget differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $budgetResults = @(& cargo.exe test --locked --offline --test work_budget -- --nocapture --test-threads=1)'
        '      - name: R236 native DXGI budget ABI selftest'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $observedDxgi = @(& pwsh -NoProfile -NonInteractive -File ./tests/r236-dxgi-budget.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '      - name: R237 changing DXGI budget admission differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $dynamicResults = @(& cargo.exe test --locked --offline --test dxgi_admission -- --nocapture --test-threads=1)'
        '      - name: R240 native D3D12 copy fence selftest'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $d3d12Results = @(& pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '          $r244ExpectedMarkers = @('
        '              ''R244_FAIL_CLOSED_DIFFERENTIAL_PASS negatives=4 positive=1'','
        '              ''R240_NATIVE_D3D12_CI_SELFTEST_PASS'''
        '          )'
        '      - name: R271 DXIL source-keyed precompile cache differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $cacheResults = @(& pwsh -NoProfile -NonInteractive -File ./tests/r271-precompile-cache.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '          if ($LASTEXITCODE -ne 0 -or $cacheResults -cnotcontains ''R271_DXIL_PRECOMPILE_HIT_MISS_PASS cases=2'' -or $cacheResults -cnotcontains ''R271_DXIL_PRECOMPILE_NO_REWRITE_PASS'' -or $cacheResults -cnotcontains ''R271_DXIL_PRECOMPILE_INVALIDATION_PASS cases=3'' -or $cacheResults -cnotcontains ''R271_DXIL_PRECOMPILE_NEGATIVES_PASS cases=4'' -or $cacheResults -cnotcontains ''R272_SOURCE_PREPROCESSOR_NEGATIVES_PASS cases=2'' -or $cacheResults -cnotcontains ''R279_DXIL_FORGED_DIGEST_MAGIC_NEGATIVE_PASS cases=1'' -or $cacheResults -cnotcontains ''R280_DXBC_CONTAINER_SIZE_NEGATIVE_PASS cases=1'' -or $cacheResults -cnotcontains ''R284_DXBC_PART_BOUNDS_NEGATIVES_PASS cases=2'' -or $cacheResults -cnotcontains ''R285_DXBC_PART_SPAN_NEGATIVES_PASS cases=2'' -or $cacheResults -cnotcontains ''R271_OWNED_TEST_SCRATCH_CLEANED'') {'
        '            throw ''R271_PRECOMPILE_NATIVE_CI_FAILED'''
        '          }'
        '          $cacheResults | ForEach-Object { Write-Output $_ }'
        '          Write-Output ''R271_PRECOMPILE_NATIVE_CI_PASS'''
        '      - name: R259 native DXIL compute selftest'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $computeResults = @(& pwsh -NoProfile -NonInteractive -File ./tests/r259-dxil-compute.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '      - name: R250 native Win64 virtual unwind and SDK layout oracle'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $layout = @(& pwsh -NoProfile -NonInteractive -File ./tests/r250-win64-context-layout.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '          $native = @(& cargo.exe test --locked --offline --test import_bridge r250_cli_reconstructs_native_prolog_body_and_epilog -- --nocapture --test-threads=1)'
        '          Write-Output ''R250_NATIVE_UNWIND_CI_PASS'''
        '      - name: R253 first-hop redacted import coverage differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $firstHop = @(& cargo.exe test --locked --offline --test import_symbols r253_first_hop_coverage_is_redacted_and_never_admits_guest_execution -- --exact --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($firstHop -join "`n") -notlike ''*R253_FIRST_HOP_REDACTED_CANDIDATE_PASS positives=1 negatives=2*'')) {'
        '            throw ''R253_NATIVE_FIRST_HOP_ORACLE_FAILED'''
        '          }'
        '          Write-Output ''R253_FIRST_HOP_NATIVE_CI_PASS'''
        '      - name: R255 first-uncovered import-coordinate differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $uncovered = @(& cargo.exe test --locked --offline --test import_symbols r255_first_non_candidate_location_is_redacted_and_never_admits_guest_code -- --exact --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($uncovered -join "`n") -notlike ''*R255_FIRST_NON_CANDIDATE_DIFFERENTIAL_PASS cases=5*'')) {'
        '            throw ''R255_NATIVE_FIRST_DIFFERENCE_FAILED'''
        '          }'
        '          Write-Output ''R255_FIRST_UNCOVERED_NATIVE_CI_PASS'''
        '      - name: R255 source-bound import contract audit differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $audit = @(& cargo.exe test --locked --offline --test import_contracts -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0) { throw ''R255_IMPORT_CONTRACT_NATIVE_TEST_FAILED'' }'
        '          $r255ExpectedMarkers = @('
        '              ''R253_CONTRACT_FIRST_GAP_CLI_PASS'','
        '              ''R253_LATE_INVALID_ORDINAL_NO_PARTIAL_RECEIPT_PASS'','
        '              ''R253_DLL_CASE_AND_SYMBOL_CASE_DIFFERENTIAL_PASS'','
        '              ''R253_MALFORMED_IAT_NO_PARTIAL_RECEIPT_PASS'','
        '              ''R253_SHARED_PARSER_DIFFERENTIAL_PASS positives=2 negatives=2'','
        '              ''R256_APISET_BOOST_FIRST_IMPORT_PASS'','
        '              ''R256_APISET_CASE_VERSION_DIFFERENTIAL_PASS'','
        '              ''R256_ALL_KNOWN_APISET_STILL_NO_BOOT_PASS'','
        '              ''R256_APISET_ORDINAL_NO_INFERRED_NAME_PASS'','
        '              ''R256_APISET_LATE_INVALID_NO_PARTIAL_REPORT_PASS'','
        '              ''R257_APISET_PID_TID_SHARED_FIRST_HOP_PASS'','
        '              ''R257_APISET_PID_TID_NEGATIVES_PASS'''
        '          )'
        '          foreach ($marker in $r255ExpectedMarkers) {'
        '            if (($audit -join "`n") -notlike (''*'' + $marker + ''*'')) {'
        '              throw (''R255_IMPORT_CONTRACT_WITNESS_MISSING '' + $marker)'
        '            }'
        '          }'
        '          Write-Output ''R255_IMPORT_CONTRACT_CI_PASS cases=5'''
        '          Write-Output ''R256_APISET_TYPED_CONTRACT_CI_PASS cases=5'''
        '          Write-Output ''R257_APISET_PID_TID_CI_PASS cases=2'''
        '      - name: R257 read-only external runtime observer selftest'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $probe = @(& pwsh -NoProfile -NonInteractive -File ./tests/r257-victory-live.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '          if ($LASTEXITCODE -ne 0 -or (($probe -join "`n") -notlike ''*R257_NATIVE_OBSERVER_CONTRACT_PASS cases=5*'')) {'
        '            throw ''R257_OBSERVER_CI_SELFTEST_FAILED'''
        '          }'
        '      - name: R264 public API-set loader first-gap differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $apiSetProbe = @(& cargo.exe test --locked --offline --test import_contracts r264_ -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($apiSetProbe -join [Environment]::NewLine) -notlike ''*R264_SINGLE_SCAN_FIRST_GAP_PASS*'') -or (($apiSetProbe -join [Environment]::NewLine) -notlike ''*R264_APISET_LOADER_NAME_ONLY_PASS*'') -or (($apiSetProbe -join [Environment]::NewLine) -notlike ''*R264_V110_PUBLIC_APISET_LOADER_PASS*'') -or (($apiSetProbe -join [Environment]::NewLine) -notlike ''*R264_APISET_CASE_MODULE_ORDINAL_NEGATIVES_PASS cases=4*'') -or (($apiSetProbe -join [Environment]::NewLine) -notlike ''*R264_CORRUPT_IAT_NO_PARTIAL_OBSERVATION_PASS*'')) {'
        '            throw ''R264_APISET_NATIVE_CI_FAILED'''
        '          }'
        '          Write-Output ''R264_APISET_NATIVE_CI_PASS'''
        '      - name: R263 bounded first-gap host export name differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $hostProbe = @(& cargo.exe test --locked --offline --test import_contracts r26 -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($hostProbe -join [Environment]::NewLine) -notlike ''*R263_PUBLIC_HOST_NAME_ONLY_PASS*'') -or (($hostProbe -join [Environment]::NewLine) -notlike ''*R263_WRONG_CASE_MODULE_ORDINAL_REJECTED cases=3*'') -or (($hostProbe -join [Environment]::NewLine) -notlike ''*R263_LATE_CORRUPT_IAT_NO_RECEIPT_PASS*'') -or (($hostProbe -join [Environment]::NewLine) -notlike ''*R264_SINGLE_VALIDATED_IMPORT_PASS*'') -or (($hostProbe -join [Environment]::NewLine) -notlike ''*R264_LATE_INVALID_IAT_NO_ADVISORY_PASS*'')) {'
        '            throw ''R263_HOST_NAME_CI_FAILED'''
        '          }'
        '          Write-Output ''R263_FIRST_GAP_HOST_NAME_CI_PASS'''
        '      - name: R261 bounded live DXGI telemetry differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $live = @(& cargo.exe test --locked --offline --test r256_gpu_fence_trace r261_ -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($live -join "`n") -notlike ''*R261_LIVE_DXGI_FIELDS_REJECTED cases=4*'') -or (($live -join "`n") -notlike ''*R261_LIVE_OVERBUDGET_ALLOWED cases=1*'')) {'
        '            throw ''R261_GPU_LIVE_CI_FAILED'''
        '          }'
        '          Write-Output ''R261_GPU_LIVE_NATIVE_CI_PASS'''
        '      - name: R262 sparse PE image header-only native differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $sparse = @(& cargo.exe test --locked --offline --test sparse_layout -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($sparse -join [Environment]::NewLine) -notlike ''*R262_LARGE_LAYOUT_CLI_PASS*'') -or (($sparse -join [Environment]::NewLine) -notlike ''*R262_SPARSE_NEGATIVES_PASS cases=7*'') -or (($sparse -join [Environment]::NewLine) -notlike ''*R262_HEADER_ONLY_PLAN_PASS file_virtual=1073741824 header_read_limit=2048*'') -or (($sparse -join [Environment]::NewLine) -notlike ''*R262_REORDERED_NONOVERLAP_PASS*'')) {'
        '            throw ''R262_SPARSE_NATIVE_CI_FAILED'''
        '          }'
        '          Write-Output ''R262_SPARSE_NATIVE_CI_PASS cases=4'''
        '      - name: R264 Windows sparse virtual memory ownership differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $vm = @(& cargo.exe test --locked --offline --test sparse_vm -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($vm -join [Environment]::NewLine) -notlike ''*R264_VIRTUAL_RESERVE_SELECTIVE_COMMIT_PASS reserved=201326592 committed=8192*'') -or (($vm -join [Environment]::NewLine) -notlike ''*R264_PRECOMMIT_FAIL_CLOSED_PASS negatives=7*'') -or (($vm -join [Environment]::NewLine) -notlike ''*R264_MALFORMED_RESERVATION_REJECTED cases=5*'') -or (($vm -join [Environment]::NewLine) -notlike ''*R264_RELEASE_CYCLES_PASS cycles=32 guest_executed=0*'')) {'
        '            throw ''R264_SPARSE_VM_NATIVE_CI_FAILED'''
        '          }'
        '          Write-Output ''R264_SPARSE_VM_NATIVE_CI_PASS cases=4'''
        '      - name: R266 sparse PE raw-byte Win32 read-only differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $rawPages = @(& cargo.exe test --locked --offline --test sparse_raw_pages -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($rawPages -join [Environment]::NewLine) -notlike ''*R266_RAW_PAGE_ORACLE_PASS reserved=201326592 committed=12288 pages=3 guest_executed=0*'') -or (($rawPages -join [Environment]::NewLine) -notlike ''*R266_FILE_METADATA_NEGATIVES_PASS cases=5*'') -or (($rawPages -join [Environment]::NewLine) -notlike ''*R266_PAGE_PRECOMMIT_NEGATIVES_PASS cases=7*'') -or (($rawPages -join [Environment]::NewLine) -notlike ''*R266_PAGE_COPY_RELEASE_PASS cycles=64 guest_executed=0*'')) {'
        '            throw ''R266_NATIVE_RAW_PAGE_CI_FAILED'''
        '          }'
        '          Write-Output ''R266_NATIVE_RAW_PAGE_CI_PASS cases=4'''
        '      - name: R268 exact PE Win64 six-argument indirect IAT differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $sixArgs = @(& cargo.exe test --locked --offline --test six_arg_import -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or ($sixArgs -cnotcontains ''test r268_six_win64_arguments_survive_indirect_iat_call ... R268_SIX_ARG_IAT_NATIVE_PASS cases=10'') -or ($sixArgs -cnotcontains ''test r268_nonallowlisted_machine_and_import_mutations_are_rejected ... R268_SIX_ARG_MUTANTS_REJECTED cases=12'') -or ($sixArgs -cnotcontains ''test r268_repeat_native_wx_iat_and_unwind_lifetimes ... R268_SIX_ARG_LIFETIME_PASS iterations=32'')) {'
        '            throw ''R268_SIX_ARG_NATIVE_CI_FAILED'''
        '          }'
        '          $sixArgs | ForEach-Object { Write-Output $_ }'
        '          Write-Output ''R268_SIX_ARG_CI_PASS cases=3'''
        '      - name: R269 fixed PE owned Win64 thread IAT differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $ownedThread = @(& cargo.exe test --locked --offline --test owned_thread_import -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($ownedThread -join [Environment]::NewLine) -notlike ''*R269_GUEST_IAT_OWNED_THREAD_PASS cases=4*'') -or (($ownedThread -join [Environment]::NewLine) -notlike ''*R269_GUEST_IAT_NEGATIVES_PASS cases=15*'') -or (($ownedThread -join [Environment]::NewLine) -notlike ''*R269_GUEST_IAT_THREAD_LIFETIME_PASS iterations=32*'')) {'
        '            throw ''R269_OWNED_THREAD_IAT_CI_FAILED'''
        '          }'
        '          $ownedThread | ForEach-Object { Write-Output $_ }'
        '          Write-Output ''R269_OWNED_THREAD_IAT_NATIVE_CI_PASS cases=3'''
        '      - name: R269 native GPU failure witness differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $fault = @(& cargo.exe test --locked --offline --test r256_gpu_fence_trace r269_native_gpu_failure_cannot_hide_behind_complete_success_receipt -- --exact --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($fault -join [Environment]::NewLine) -notlike ''*R269_GPU_FAULT_WITNESS_NEGATIVES_PASS cases=10*'')) {'
        '            throw ''R269_NATIVE_GPU_FAULT_CI_FAILED'''
        '          }'
        '          $fault | ForEach-Object { Write-Output $_ }'
        '          Write-Output ''R269_NATIVE_GPU_FAULT_CI_PASS'''
        '      - name: R258 bounded WER fail-fast signature differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $wer = @(& pwsh -NoProfile -NonInteractive -File ./tests/r258-wer-crash.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '          if ($LASTEXITCODE -ne 0 -or (($wer -join "`n") -notlike ''*R258_NATIVE_WER_CONTRACT_PASS cases=9*'')) {'
        '            throw ''R258_WER_CI_DIFFERENTIAL_FAILED'''
        '          }'
        '      - name: R260 bounded x64 minidump and CLI differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $dump = @(& cargo.exe test --locked --offline --test minidump_fault -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or'
        '              (($dump -join "`n") -notlike ''*R260_MINIDUMP_SYNTHETIC_PASS cases=9 negatives=8*'') -or'
        '              (($dump -join "`n") -notlike ''*R260_MINIDUMP_CLI_ROUNDTRIP_PASS*'') -or'
        '              (($dump -join "`n") -notlike ''*R260_MINIDUMP_CLI_BAD_MAGIC_REJECTED_PASS*'')) {'
        '            throw ''R260_MINIDUMP_CI_DIFFERENTIAL_FAILED'''
        '          }'
    ) -join [Environment]::NewLine
    Assert-NativeCi $nativeFixture
    # R271: an omitted manual trigger must fail before native gate acceptance.
    $withoutDispatch = $nativeFixture.Replace('  workflow_dispatch:', '')
    $caught = $false
    try { Assert-NativeCi $withoutDispatch } catch {
        $caught = $_.Exception.Message -ceq 'R271_EXACT_MAIN_DISPATCH_REQUIRED'
    }
    if (-not $caught) { throw 'R271_MANUAL_DISPATCH_FAIL_OPEN' }
    Write-Output 'R271_MANUAL_DISPATCH_NEGATIVE_PASS cases=1'
    # R275: manual workflow success is not a PR merge-context status.
    # Both default-branch push and pull_request triggers are mandatory.
    $separator = [Environment]::NewLine
    $requiredEvents = @(
        ('  push:' + $separator + '    branches: [main]')
        ('  pull_request:' + $separator + '    branches: [main]')
    )
    foreach ($event in $requiredEvents) {
        if (-not $nativeFixture.Contains($event)) { throw 'R275_CI_EVENT_FIXTURE_DRIFT' }
        foreach ($mutation in @('', $event.Replace('[main]', '[dev]'))) {
            $mutant = $nativeFixture.Replace($event, $mutation)
            if ($mutant -ceq $nativeFixture) { throw 'R275_EVENT_MUTANT_NOT_APPLIED' }
            $caught = $false
            try { Assert-NativeCi $mutant } catch {
                $caught = $_.Exception.Message -ceq 'R275_DEFAULT_BRANCH_EVENT_REQUIRED'
            }
            if (-not $caught) { throw 'R275_EVENT_TRIGGER_FAIL_OPEN' }
        }
    }
    Write-Output 'R275_DEFAULT_BRANCH_EVENT_NEGATIVES_PASS cases=4'
    # R277: duplicated or missing root event map must never get a PASS.
    foreach ($mutant in @(
        $nativeFixture.Replace('on:', ''),
        ($nativeFixture + [Environment]::NewLine + 'on:' + [Environment]::NewLine + '  workflow_dispatch:')
    )) {
        if ($mutant -ceq $nativeFixture) { throw 'R277_ROOT_EVENT_MUTANT_NOT_APPLIED' }
        $caught = $false
        try { Assert-NativeCi $mutant } catch {
            $caught = $_.Exception.Message -ceq 'R277_ON_BLOCK_REQUIRED'
        }
        if (-not $caught) { throw 'R277_EVENT_ROOT_FAIL_OPEN' }
    }
    Write-Output 'R277_EVENT_ROOT_NEGATIVES_PASS cases=2'
    # R252 test-first: losing a mandatory R250 marker or its assertion must fail.
    $r252Mutations = @(
        '              ''R250_TWO_IMPORT_WIN64_ABI_PASS cases=6'','
        '              ''R250_CLI_PID_HOST_IAT_PASS positives=4 negatives=4'''
        '              throw (''R250_REQUIRED_MARKER_MISSING '' + $marker)'
    )
    foreach ($removed in $r252Mutations) {
        $mutant = $nativeFixture.Replace($removed, '')
        if ($removed -like '*R250_CLI_PID_HOST_IAT_PASS*') {
            # Removing the final array element must also remove the previous comma.
            $mutant = $mutant.Replace(
                "              'R250_NAMED_PID_HOST_ABI_PASS cases=6 negatives=8',",
                "              'R250_NAMED_PID_HOST_ABI_PASS cases=6 negatives=8'")
        }
        if ($mutant -ceq $nativeFixture) { throw 'R252_MUTANT_NOT_APPLIED' }
        $caught = $false
        try { Assert-NativeCi $mutant } catch {
            $caught = $_.Exception.Message -like 'R252_*'
        }
        if (-not $caught) { throw ('R252_R250_MARKER_FAIL_OPEN ' + $removed) }
    }
    $r252NoThrow = $nativeFixture.Replace(
        '              throw (''R250_REQUIRED_MARKER_MISSING '' + $marker)',
        '              Write-Output (''R250_REQUIRED_MARKER_MISSING '' + $marker)')
    $caught = $false
    try { Assert-NativeCi $r252NoThrow } catch {
        $caught = $_.Exception.Message -like 'R252_*'
    }
    if (-not $caught) { throw 'R252_NO_THROW_MARKER_CHECK_ACCEPTED' }
    Write-Output 'R252_R250_MARKER_NEGATIVES_PASS cases=4'
    foreach ($drop in @('    needs: publication-policy', '      - name: Native Rust regression tests', '      - name: Cross-format Git blob SHA-1 and SHA-256', '      - name: R228 bounded native import scan', '      - name: Native executable positive and negative', '      - name: R222 native Windows import TLS differential', '          $observed = @(& $script -RepoRoot $env:GITHUB_WORKSPACE)', '      - name: R230 native x64 machine code differential', '          $entryResults = @(& cargo.exe test --locked --offline --test native_entry -- --nocapture --test-threads=1)', '      - name: R233 fixed synthetic PE entry differential', '          $mappedResults = @(& cargo.exe test --locked --offline --test mapped_entry -- --nocapture --test-threads=1)', '      - name: R234 fixed Win64 synthetic IAT callback differential', '          $bridgeResults = @(& cargo.exe test --locked --offline --test import_bridge -- --nocapture --test-threads=1)', '      - name: R235 bounded host work budget differential', '          $budgetResults = @(& cargo.exe test --locked --offline --test work_budget -- --nocapture --test-threads=1)')) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $_.Exception.Message -like 'R211_NATIVE_CI_INCOMPLETE *' }
        if (-not $caught) { throw ('R216_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    # R287: a source-matched native CLI is not optional. Deleting each
    # required line from the actual workflow must fail closed.
    $r287Required = @(
        '      - name: R285 source-bound native metadata CLI admission'
        '          $coverage = @(& $exe coverage $exe)'
        '          $triage = @(& $exe triage $exe)'
        "          Write-Output 'R285_NATIVE_CLI_SOURCE_BOUNDARY_PASS positives=2 negatives=1'"
    )
    foreach ($requiredLine in $r287Required) {
        if (-not $nativeFixture.Contains($requiredLine)) { throw 'R287_CLI_FIXTURE_MISSING' }
        $mutant = $nativeFixture.Replace($requiredLine, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R287_NATIVE_CLI_GATE_FAIL_OPEN ' + $requiredLine) }
    }
    Write-Output 'R287_NATIVE_CLI_GATE_NEGATIVES_PASS cases=4'
    # R288: deleting the Windows mutation-test invocation or its fail gate
    # must not produce a green publication policy.
    $r288Required = @(
        '      - name: R288 fail-closed owner admission mutation negative'
        '          pwsh -NoProfile -NonInteractive -File ./tests/r288-owner-title-admission.ps1'
        '          if ($LASTEXITCODE -ne 0) { throw ''R288_OWNER_ADMISSION_MUTATION_FAILED'' }'
        "          Write-Output 'R288_OWNER_ADMISSION_MUTATION_CI_PASS'"
    )
    foreach ($requiredLine in $r288Required) {
        if (-not $nativeFixture.Contains($requiredLine)) { throw 'R288_CI_FIXTURE_MISSING' }
        $mutant = $nativeFixture.Replace($requiredLine, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $_.Exception.Message -like 'R211_NATIVE_CI_INCOMPLETE *' }
        if (-not $caught) { throw ('R288_CI_FAIL_OPEN ' + $requiredLine) }
    }
    Write-Output 'R288_OWNER_ADMISSION_CI_MUTANTS_PASS cases=4'
    # R235 - mutate the original full synthetic native job; expect rejection.
    $cargoCommands = @(
        '        run: cargo fmt --all -- --check'
        '        run: cargo clippy --workspace --all-targets --locked -- -D warnings'
        '        run: cargo test --workspace --locked -- --test-threads=1'
        '        run: cargo build --workspace --locked'
    )
    foreach ($command in $cargoCommands) {
        if (-not $nativeFixture.Contains($command)) { throw ('R235_NOOP_FIXTURE_MISSING ' + $command) }
        $mutant = $nativeFixture.Replace($command, "        run: Write-Output 'R235_NOOP'")
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R235_CARGO_NOOP_ACCEPTED ' + $command) }
    }
    Write-Output 'R235_CARGO_NOOP_MUTANTS_REJECTED cases=4'
    # R289: default-members must not silently exclude new workspace crates.
    foreach ($scoped in @(
        '        run: cargo clippy --workspace --all-targets --locked -- -D warnings'
        '        run: cargo test --workspace --locked -- --test-threads=1'
        '        run: cargo build --workspace --locked'
    )) {
        if (-not $nativeFixture.Contains($scoped)) { throw ('R289_SCOPE_FIXTURE_MISSING ' + $scoped) }
        $mutant = $nativeFixture.Replace($scoped, $scoped.Replace(' --workspace', ''))
        if ($mutant -ceq $nativeFixture) { throw 'R289_SCOPE_MUTATION_NOT_APPLIED' }
        $caught = $false
        try { Assert-NativeCi $mutant } catch {
            $caught = $_.Exception.Message -like 'R235_NATIVE_CARGO_COMMAND_MISMATCH*'
        }
        if (-not $caught) { throw 'R289_UNSCOPED_CARGO_ADMITTED' }
    }
    Write-Output 'R289_WORKSPACE_SCOPE_NEGATIVES_PASS cases=3'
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
    # R236 refuses a missing native DXGI step, missing exact invocation
    # and a command displaced into an unrelated CI step.
    $r236Command = '          $observedDxgi = @(& pwsh -NoProfile -NonInteractive -File ./tests/r236-dxgi-budget.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
    foreach ($drop in @('      - name: R236 native DXGI budget ABI selftest', $r236Command)) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R236_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    $misplaced = $nativeFixture.Replace($r236Command, '')
    $misplaced = $misplaced.Replace('      - name: Rust format', ($r236Command + "`n      - name: Rust format"))
    $caught = $false
    try { Assert-NativeCi $misplaced } catch { $caught = $true }
    if (-not $caught) { throw 'R236_MISPLACED_COMMAND_ACCEPTED' }
    Write-Output 'R236_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=3'
    # Fail closed on the R237 step or its command disappearing, being moved,
    # or being replaced by an advisory disabled command.
    $r237Command = '          $dynamicResults = @(& cargo.exe test --locked --offline --test dxgi_admission -- --nocapture --test-threads=1)'
    foreach ($drop in @('      - name: R237 changing DXGI budget admission differential', $r237Command)) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R237_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    $moved = $nativeFixture.Replace($r237Command, '')
    $moved = $moved.Replace('      - name: Rust format', ($r237Command + "`n      - name: Rust format"))
    $caught = $false
    try { Assert-NativeCi $moved } catch { $caught = $true }
    if (-not $caught) { throw 'R237_MISPLACED_NATIVE_GATE_ACCEPTED' }
    $disabled = $nativeFixture.Replace('      - name: R237 changing DXGI budget admission differential', "      - name: R237 changing DXGI budget admission differential`n        if: false")
    $caught = $false
    try { Assert-NativeCi $disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R237_SKIPPED_NATIVE_GATE_ACCEPTED' }
    Write-Output 'R237_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=4'
    # R240: original compiler + mutation controls must stay in a named,
    # enabled Windows native CI step with the exact executable invocation.
    $r240Step = '      - name: R240 native D3D12 copy fence selftest'
    $r240Cmd = '          $d3d12Results = @(& pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
    foreach ($drop in @($r240Step, $r240Cmd)) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R240_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    $moved = $nativeFixture.Replace($r240Cmd, '')
    $moved = $moved.Replace('      - name: Rust format', ($r240Cmd + [Environment]::NewLine + '      - name: Rust format'))
    $caught = $false
    try { Assert-NativeCi $moved } catch { $caught = $true }
    if (-not $caught) { throw 'R240_MISPLACED_NATIVE_GATE_ACCEPTED' }
    $skipped = $nativeFixture.Replace($r240Step, ($r240Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R240_SKIPPED_NATIVE_GATE_ACCEPTED' }
    Write-Output 'R240_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=4'
    $r259Step = '      - name: R259 native DXIL compute selftest'
    $r259Cmd = '          $computeResults = @(& pwsh -NoProfile -NonInteractive -File ./tests/r259-dxil-compute.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
    foreach ($drop in @($r259Step, $r259Cmd)) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R259_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    $disabled = $nativeFixture.Replace($r259Step, ($r259Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R259_SKIPPED_NATIVE_GATE_ACCEPTED' }
    Write-Output 'R259_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=3'
    # R271: each missing native witness, command, throw or disabled
    # workflow step must reject publication, not merely suppress a PASS.
    $r271Step = '      - name: R271 DXIL source-keyed precompile cache differential'
    $r271Missing = @(
        $r271Step
        '          $cacheResults = @(& pwsh -NoProfile -NonInteractive -File ./tests/r271-precompile-cache.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        'R271_DXIL_PRECOMPILE_HIT_MISS_PASS cases=2'
        'R271_DXIL_PRECOMPILE_NO_REWRITE_PASS'
        'R271_DXIL_PRECOMPILE_INVALIDATION_PASS cases=3'
        'R271_DXIL_PRECOMPILE_NEGATIVES_PASS cases=4'
        'R272_SOURCE_PREPROCESSOR_NEGATIVES_PASS cases=2'
        'R279_DXIL_FORGED_DIGEST_MAGIC_NEGATIVE_PASS cases=1'
        'R280_DXBC_CONTAINER_SIZE_NEGATIVE_PASS cases=1'
        'R284_DXBC_PART_BOUNDS_NEGATIVES_PASS cases=2'
        'R285_DXBC_PART_SPAN_NEGATIVES_PASS cases=2'
        'R271_OWNED_TEST_SCRATCH_CLEANED'
        '            throw ''R271_PRECOMPILE_NATIVE_CI_FAILED'''
        '          Write-Output ''R271_PRECOMPILE_NATIVE_CI_PASS'''
    )
    foreach ($missing in $r271Missing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R271_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R271_NATIVE_CI_FAIL_OPEN ' + $missing) }
    }
    $disabled271 = $nativeFixture.Replace($r271Step, ($r271Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabled271 } catch { $caught = $true }
    if (-not $caught) { throw 'R271_NATIVE_CI_DISABLED_ACCEPTED' }
    Write-Output 'R271_NATIVE_CI_NEGATIVES_PASS cases=14'
    # R250 RED: removing, relocating or disabling the SDK/Rust oracle
    # must make publication policy reject the workflow.
    $r250Step = '      - name: R250 native Win64 virtual unwind and SDK layout oracle'
    $r250Layout = '          $layout = @(& pwsh -NoProfile -NonInteractive -File ./tests/r250-win64-context-layout.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
    $r250Rust = '          $native = @(& cargo.exe test --locked --offline --test import_bridge r250_cli_reconstructs_native_prolog_body_and_epilog -- --nocapture --test-threads=1)'
    foreach ($drop in @($r250Step, $r250Layout, $r250Rust)) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R250_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    $moved = $nativeFixture.Replace($r250Layout, '')
    $moved = $moved.Replace('      - name: Rust format', ($r250Layout + [Environment]::NewLine + '      - name: Rust format'))
    $caught = $false
    try { Assert-NativeCi $moved } catch { $caught = $true }
    if (-not $caught) { throw 'R250_MISPLACED_NATIVE_GATE_ACCEPTED' }
    $skipped = $nativeFixture.Replace($r250Step, ($r250Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R250_SKIPPED_NATIVE_GATE_ACCEPTED' }
    $r250Marker = "          Write-Output 'R250_NATIVE_UNWIND_CI_PASS'"
    $withoutMarker = $nativeFixture.Replace($r250Marker, '')
    if ($withoutMarker -ceq $nativeFixture) { throw 'R250_MARKER_FIXTURE_MISSING' }
    $caught = $false
    try { Assert-NativeCi $withoutMarker } catch { $caught = $true }
    if (-not $caught) { throw 'R250_NATIVE_WITNESS_REMOVAL_ACCEPTED' }
    Write-Output 'R250_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=6'
    $r253Step = '      - name: R253 first-hop redacted import coverage differential'
    $r253Cmd = '          $firstHop = @(& cargo.exe test --locked --offline --test import_symbols r253_first_hop_coverage_is_redacted_and_never_admits_guest_execution -- --exact --nocapture --test-threads=1)'
    $r253Throw = '            throw ''R253_NATIVE_FIRST_HOP_ORACLE_FAILED'''
    foreach ($drop in @($r253Step, $r253Cmd, $r253Throw)) {
        if (-not $nativeFixture.Contains($drop)) { throw 'R253_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R253_MANDATORY_CI_CONTRACT_BYPASSED ' + $drop) }
    }
    $skipped = $nativeFixture.Replace($r253Step, ($r253Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R253_SKIPPED_CI_STEP_ACCEPTED' }
    Write-Output 'R253_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=4'
    # R255 first-uncovered coordinate evidence must be a distinct enabled CI gate.
    $r255CoordinateStep = '      - name: R255 first-uncovered import-coordinate differential'
    $r255CoordinateCmd = '          $uncovered = @(& cargo.exe test --locked --offline --test import_symbols r255_first_non_candidate_location_is_redacted_and_never_admits_guest_code -- --exact --nocapture --test-threads=1)'
    $r255CoordinateThrow = '            throw ''R255_NATIVE_FIRST_DIFFERENCE_FAILED'''
    foreach ($drop in @($r255CoordinateStep, $r255CoordinateCmd, $r255CoordinateThrow)) {
        if (-not $nativeFixture.Contains($drop)) { throw 'R255_COORDINATE_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R255_COORDINATE_CI_BYPASS ' + $drop) }
    }
    $skip = $nativeFixture.Replace($r255CoordinateStep, ($r255CoordinateStep + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $skip } catch { $caught = $true }
    if (-not $caught) { throw 'R255_COORDINATE_DISABLED_CI_ACCEPTED' }
    $noMarker = $nativeFixture.Replace("          Write-Output 'R255_FIRST_UNCOVERED_NATIVE_CI_PASS'", '')
    $caught = $false
    try { Assert-NativeCi $noMarker } catch { $caught = $true }
    if (-not $caught) { throw 'R255_COORDINATE_MISSING_MARKER_ACCEPTED' }
    Write-Output 'R255_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=5'
    # R255 test-first fail-open: the real contract test command and five
    # negative/positive witnesses must be required in native Windows CI.
    $r255Step = '      - name: R255 source-bound import contract audit differential'
    $r255Cmd = '          $audit = @(& cargo.exe test --locked --offline --test import_contracts -- --nocapture --test-threads=1)'
    $r255Marker = '              ''R253_CONTRACT_FIRST_GAP_CLI_PASS'','
    $r255Throw = '              throw (''R255_IMPORT_CONTRACT_WITNESS_MISSING '' + $marker)'
    foreach ($removed in @($r255Step, $r255Cmd, $r255Marker, $r255Throw)) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R255_MUTANT_NOT_APPLIED' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R255_CONTRACT_CI_FAIL_OPEN ' + $removed) }
    }
    $r255Skipped = $nativeFixture.Replace(
        $r255Step, ($r255Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $r255Skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R255_DISABLED_CONTRACT_STEP_ACCEPTED' }
    Write-Output 'R255_CONTRACT_CI_NEGATIVES_PASS cases=5'
    # R256 GREEN: removal of any one typed API-set witness, or its
    # native success marker, must be rejected by the real AST gate.
    $r256Witnesses = @(
        "              'R256_APISET_BOOST_FIRST_IMPORT_PASS',"
        "              'R256_APISET_CASE_VERSION_DIFFERENTIAL_PASS',"
        "              'R256_ALL_KNOWN_APISET_STILL_NO_BOOT_PASS',"
        "              'R256_APISET_ORDINAL_NO_INFERRED_NAME_PASS',"
        "              'R256_APISET_LATE_INVALID_NO_PARTIAL_REPORT_PASS'"
        "          Write-Output 'R256_APISET_TYPED_CONTRACT_CI_PASS cases=5'"
    )
    foreach ($removed in $r256Witnesses) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R256_MUTANT_NOT_APPLIED' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R256_APISET_CI_FAIL_OPEN ' + $removed) }
    }
    Write-Output 'R256_APISET_CI_NEGATIVES_PASS cases=6'
    # R257: source-bound real Win64 contract markers must survive in their native step.
    $r257Witnesses = @(
        "              'R257_APISET_PID_TID_SHARED_FIRST_HOP_PASS',"
        "              'R257_APISET_PID_TID_NEGATIVES_PASS'"
        "          Write-Output 'R257_APISET_PID_TID_CI_PASS cases=2'"
    )
    foreach ($removed in $r257Witnesses) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R257_CI_FIXTURE_NOT_APPLIED' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R257_APISET_CI_FAIL_OPEN ' + $removed) }
    }
    Write-Output 'R257_APISET_CI_NEGATIVES_PASS cases=3'
    # R257 RED controls: command loss, marker loss, throw loss and disabled step.
    $r257Step = '      - name: R257 read-only external runtime observer selftest'
    $r257Cmd = '          $probe = @(& pwsh -NoProfile -NonInteractive -File ./tests/r257-victory-live.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
    $r257Marker = 'R257_NATIVE_OBSERVER_CONTRACT_PASS cases=5'
    $r257Throw = '            throw ''R257_OBSERVER_CI_SELFTEST_FAILED'''
    foreach ($drop in @($r257Step, $r257Cmd, $r257Marker, $r257Throw)) {
        if (-not $nativeFixture.Contains($drop)) { throw 'R257_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R257_NATIVE_CI_FAIL_OPEN ' + $drop) }
    }
    $skipped = $nativeFixture.Replace($r257Step,
        ($r257Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R257_DISABLED_NATIVE_OBSERVER_STEP_ACCEPTED' }
    Write-Output 'R257_NATIVE_CI_NEGATIVES_PASS cases=5'
    # R258 GREEN: removing or disabling the native WER witness must
    # fail the same parser/AST gate used on the checked-in workflow.
    $r258Step = '      - name: R258 bounded WER fail-fast signature differential'
    $r258Command = '          $wer = @(& pwsh -NoProfile -NonInteractive -File ./tests/r258-wer-crash.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
    $r258Marker = 'R258_NATIVE_WER_CONTRACT_PASS cases=9'
    $r258Throw = '            throw ''R258_WER_CI_DIFFERENTIAL_FAILED'''
    foreach ($removed in @($r258Step, $r258Command, $r258Marker, $r258Throw)) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R258_NATIVE_WER_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R258_WER_NATIVE_CI_FAIL_OPEN ' + $removed) }
    }
    $r258Skipped = $nativeFixture.Replace($r258Step,
        ($r258Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $r258Skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R258_WER_DISABLED_CI_ACCEPTED' }
    Write-Output 'R258_WER_NATIVE_CI_NEGATIVES_PASS cases=5'
    # R259: removing either native Win64 call witness, the required throw
    # or the step-local successful assertion must be caught by the AST gate.
    $r259Mutants = @(
        "              'R259_APISET_NATIVE_TWO_IMPORT_PASS',"
        "              'R259_APISET_NEGATIVE_PASS mutants=7 oversized=1',"
        "              'R259_APISET_LIFETIMES_PASS serial=256 parallel=256'"
        '              throw (''R259_REQUIRED_MARKER_MISSING '' + $marker)'
        "          Write-Output 'R259_APISET_NATIVE_CI_PASS cases=3'"
    )
    foreach ($removed in $r259Mutants) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R259_MUTANT_NOT_APPLIED' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R259_NATIVE_CI_FAIL_OPEN ' + $removed) }
    }
    Write-Output 'R259_NATIVE_CI_NEGATIVES_PASS cases=5'

    # R261: mutation controls must reject name, command, throw, witnesses and skip.
    $r261Step = '      - name: R261 bounded live DXGI telemetry differential'
    $r261Command = '          $live = @(& cargo.exe test --locked --offline --test r256_gpu_fence_trace r261_ -- --nocapture --test-threads=1)'
    $r261Throw = '            throw ''R261_GPU_LIVE_CI_FAILED'''
    $r261Guard = 'R261_LIVE_DXGI_FIELDS_REJECTED cases=4'
    $r261OverBudget = 'R261_LIVE_OVERBUDGET_ALLOWED cases=1'
    foreach ($removed in @($r261Step, $r261Command, $r261Throw, $r261Guard, $r261OverBudget)) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R261_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R261_NATIVE_CI_FAIL_OPEN ' + $removed) }
    }
    $disabled = $nativeFixture.Replace($r261Step,
        ($r261Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R261_NATIVE_DISABLED_STEP_ACCEPTED' }
    Write-Output 'R261_NATIVE_CI_NEGATIVES_PASS cases=6'
    # R264: required command, markers, throw and enabled status must fail closed.
    $r264Step = '      - name: R264 public API-set loader first-gap differential'
    $r264Cmd = '          $apiSetProbe = @(& cargo.exe test --locked --offline --test import_contracts r264_ -- --nocapture --test-threads=1)'
    $r264Throw = '            throw ''R264_APISET_NATIVE_CI_FAILED'''
    $r264Single = 'R264_SINGLE_SCAN_FIRST_GAP_PASS'
    $r264Version2 = 'R264_APISET_LOADER_NAME_ONLY_PASS'
    $r264Version0 = 'R264_V110_PUBLIC_APISET_LOADER_PASS'
    $r264Negative = 'R264_APISET_CASE_MODULE_ORDINAL_NEGATIVES_PASS cases=4'
    $r264Malformed = 'R264_CORRUPT_IAT_NO_PARTIAL_OBSERVATION_PASS'
    $r264Success = "          Write-Output 'R264_APISET_NATIVE_CI_PASS'"
    foreach ($removed in @($r264Step, $r264Cmd, $r264Throw, $r264Single,
        $r264Version2, $r264Version0, $r264Negative, $r264Malformed, $r264Success)) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R264_NATIVE_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R264_NATIVE_CI_FAIL_OPEN ' + $removed) }
    }
    $r264Disabled = $nativeFixture.Replace($r264Step,
        ($r264Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $r264Disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R264_NATIVE_CI_DISABLED_STEP_ACCEPTED' }
    Write-Output 'R264_NATIVE_CI_NEGATIVES_PASS cases=10'
    # R263: fail-closed mutants of the real named Windows source gate.
    $r263Step = '      - name: R263 bounded first-gap host export name differential'
    $r263Cmd = '          $hostProbe = @(& cargo.exe test --locked --offline --test import_contracts r26 -- --nocapture --test-threads=1)'
    $r263Throw = '            throw ''R263_HOST_NAME_CI_FAILED'''
    $r263Positive = 'R263_PUBLIC_HOST_NAME_ONLY_PASS'
    $r263Negatives = 'R263_WRONG_CASE_MODULE_ORDINAL_REJECTED cases=3'
    $r263Malformed = 'R263_LATE_CORRUPT_IAT_NO_RECEIPT_PASS'
    $r263Success = "          Write-Output 'R263_FIRST_GAP_HOST_NAME_CI_PASS'"
    foreach ($removed in @($r263Step, $r263Cmd, $r263Throw, $r263Positive,
        $r263Negatives, $r263Malformed, $r263Success)) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R263_NATIVE_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R263_NATIVE_CI_FAIL_OPEN ' + $removed) }
    }
    $r263Disabled = $nativeFixture.Replace($r263Step,
        ($r263Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $r263Disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R263_NATIVE_CI_DISABLED_ACCEPTED' }
    Write-Output 'R263_NATIVE_CI_NEGATIVES_PASS cases=8'
    # R264: the same required R263/R264 step must verify the one-pass
    # count and late-invalid IAT negative; omission is not a green test.
    foreach ($witness in @('R264_SINGLE_VALIDATED_IMPORT_PASS',
        'R264_LATE_INVALID_IAT_NO_ADVISORY_PASS')) {
        if (-not $nativeFixture.Contains($witness)) { throw 'R264_NATIVE_FIXTURE_DRIFT' }
        $missing = $nativeFixture.Replace($witness, '')
        $caught = $false
        try { Assert-NativeCi $missing } catch { $caught = $true }
        if (-not $caught) { throw ('R264_NATIVE_CI_FAIL_OPEN ' + $witness) }
    }
    Write-Output 'R264_NATIVE_CI_NEGATIVES_PASS cases=2'
    # R260: fail closed if the native test, exception witness, CLI witness,
    # rejection witness or throw disappears, or the whole step is disabled.
    $r260Step = '      - name: R260 bounded x64 minidump and CLI differential'
    $r260Cmd = '          $dump = @(& cargo.exe test --locked --offline --test minidump_fault -- --nocapture --test-threads=1)'
    $r260Mark = 'R260_MINIDUMP_SYNTHETIC_PASS cases=9 negatives=8'
    $r260Cli = 'R260_MINIDUMP_CLI_ROUNDTRIP_PASS'
    $r260Reject = 'R260_MINIDUMP_CLI_BAD_MAGIC_REJECTED_PASS'
    $r260Throw = '            throw ''R260_MINIDUMP_CI_DIFFERENTIAL_FAILED'''
    foreach ($removed in @($r260Step, $r260Cmd, $r260Mark, $r260Cli, $r260Reject, $r260Throw)) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R260_MINIDUMP_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R260_MINIDUMP_CI_FAIL_OPEN ' + $removed) }
    }
    $r260Skipped = $nativeFixture.Replace($r260Step,
        ($r260Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $r260Skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R260_MINIDUMP_DISABLED_CI_ACCEPTED' }
    Write-Output 'R260_MINIDUMP_NATIVE_CI_NEGATIVES_PASS cases=7'
    # R262 native test step cannot be omitted, disabled, or reduced to an
    # advisory "PASS" without executing both the positive and negative paths.
    $r262Step = '      - name: R262 sparse PE image header-only native differential'
    $r262Missing = @(
        $r262Step
        '          $sparse = @(& cargo.exe test --locked --offline --test sparse_layout -- --nocapture --test-threads=1)'
        '            throw ''R262_SPARSE_NATIVE_CI_FAILED'''
        'R262_LARGE_LAYOUT_CLI_PASS'
        'R262_SPARSE_NEGATIVES_PASS cases=7'
        'R262_HEADER_ONLY_PLAN_PASS file_virtual=1073741824 header_read_limit=2048'
        'R262_REORDERED_NONOVERLAP_PASS'
        '          Write-Output ''R262_SPARSE_NATIVE_CI_PASS cases=4'''
    )
    foreach ($missing in $r262Missing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R262_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R262_SPARSE_CI_FAIL_OPEN ' + $missing) }
    }
    $disabled = $nativeFixture.Replace(
        $r262Step,
        ($r262Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R262_SPARSE_DISABLED_STEP_ACCEPTED' }
    Write-Output 'R262_SPARSE_NATIVE_CI_NEGATIVES_PASS cases=9'
    # R264: require one real, enabled native VM test and four exact witnesses.
    $r264Step = '      - name: R264 Windows sparse virtual memory ownership differential'
    $r264Missing = @(
        $r264Step
        '          $vm = @(& cargo.exe test --locked --offline --test sparse_vm -- --nocapture --test-threads=1)'
        '            throw ''R264_SPARSE_VM_NATIVE_CI_FAILED'''
        'R264_VIRTUAL_RESERVE_SELECTIVE_COMMIT_PASS reserved=201326592 committed=8192'
        'R264_PRECOMMIT_FAIL_CLOSED_PASS negatives=7'
        'R264_MALFORMED_RESERVATION_REJECTED cases=5'
        'R264_RELEASE_CYCLES_PASS cycles=32 guest_executed=0'
        '          Write-Output ''R264_SPARSE_VM_NATIVE_CI_PASS cases=4'''
    )
    foreach ($missing in $r264Missing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R264_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R264_NATIVE_CI_FAIL_OPEN ' + $missing) }
    }
    $disabled = $nativeFixture.Replace(
        $r264Step,
        ($r264Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R264_NATIVE_CI_DISABLED_ACCEPTED' }
    Write-Output 'R264_NATIVE_CI_NEGATIVES_PASS cases=9'
    # R266: intentionally corrupt each required native witness or CI control.
    $r266Step = '      - name: R266 sparse PE raw-byte Win32 read-only differential'
    $r266Missing = @(
        $r266Step
        '          $rawPages = @(& cargo.exe test --locked --offline --test sparse_raw_pages -- --nocapture --test-threads=1)'
        '            throw ''R266_NATIVE_RAW_PAGE_CI_FAILED'''
        'R266_RAW_PAGE_ORACLE_PASS reserved=201326592 committed=12288 pages=3 guest_executed=0'
        'R266_FILE_METADATA_NEGATIVES_PASS cases=5'
        'R266_PAGE_PRECOMMIT_NEGATIVES_PASS cases=7'
        'R266_PAGE_COPY_RELEASE_PASS cycles=64 guest_executed=0'
        '          Write-Output ''R266_NATIVE_RAW_PAGE_CI_PASS cases=4'''
    )
    foreach ($missing in $r266Missing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R266_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R266_NATIVE_CI_FAIL_OPEN ' + $missing) }
    }
    $disabledR266 = $nativeFixture.Replace(
        $r266Step,
        ($r266Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabledR266 } catch { $caught = $true }
    if (-not $caught) { throw 'R266_NATIVE_CI_DISABLED_ACCEPTED' }
    Write-Output 'R266_NATIVE_CI_NEGATIVES_PASS cases=9'
    # R268: mutation check includes direct native command, three independent
    # evidence markers, guard throw, success receipt and disabled-step bypass.
    $r268Step = '      - name: R268 exact PE Win64 six-argument indirect IAT differential'
    $r268Missing = @(
        $r268Step
        '          $sixArgs = @(& cargo.exe test --locked --offline --test six_arg_import -- --nocapture --test-threads=1)'
        'R268_SIX_ARG_IAT_NATIVE_PASS cases=10'
        'R268_SIX_ARG_MUTANTS_REJECTED cases=12'
        'R268_SIX_ARG_LIFETIME_PASS iterations=32'
        '            throw ''R268_SIX_ARG_NATIVE_CI_FAILED'''
        '          Write-Output ''R268_SIX_ARG_CI_PASS cases=3'''
    )
    foreach ($missing in $r268Missing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R268_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R268_NATIVE_CI_FAIL_OPEN ' + $missing) }
    }
    $disabledR268 = $nativeFixture.Replace(
        $r268Step,
        ($r268Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabledR268 } catch { $caught = $true }
    if (-not $caught) { throw 'R268_NATIVE_CI_DISABLED_ACCEPTED' }
    Write-Output 'R268_NATIVE_CI_NEGATIVES_PASS cases=8'
    # R269: a green test must not pass from a broader wildcard or
    # from a different count sharing the original numeric prefix.
    $exactR268Witness = '($sixArgs -cnotcontains ''test r268_six_win64_arguments_survive_indirect_iat_call ... R268_SIX_ARG_IAT_NATIVE_PASS cases=10'')'
    if (-not $nativeFixture.Contains($exactR268Witness)) { throw 'R269_EXACT_FIXTURE_DRIFT' }
    foreach ($weakened in @(
        '($sixArgs -cnotcontains ''test r268_six_win64_arguments_survive_indirect_iat_call ... R268_SIX_ARG_IAT_NATIVE_PASS cases=100'')',
        '(($sixArgs -join [Environment]::NewLine) -notlike ''*R268_SIX_ARG_IAT_NATIVE_PASS cases=10*'')'
    )) {
        $mutant = $nativeFixture.Replace($exactR268Witness, $weakened)
        $caught = $false
        try { Assert-NativeCi $mutant } catch {
            $caught = $_.Exception.Message -like 'R269_NATIVE_CI_EXACT_WITNESS_MISSING *'
        }
        if (-not $caught) { throw 'R269_EXACT_WITNESS_FAIL_OPEN' }
    }
    Write-Output 'R269_EXACT_WITNESS_NEGATIVES_PASS cases=2'
    # R269: exact command, three outcome markers, exit guard and disabled
    # step are all tested as independent contract-breaking mutations.
    $r269Step = '      - name: R269 fixed PE owned Win64 thread IAT differential'
    $r269Missing = @(
        $r269Step
        '          $ownedThread = @(& cargo.exe test --locked --offline --test owned_thread_import -- --nocapture --test-threads=1)'
        'R269_GUEST_IAT_OWNED_THREAD_PASS cases=4'
        'R269_GUEST_IAT_NEGATIVES_PASS cases=15'
        'R269_GUEST_IAT_THREAD_LIFETIME_PASS iterations=32'
        '            throw ''R269_OWNED_THREAD_IAT_CI_FAILED'''
        '          Write-Output ''R269_OWNED_THREAD_IAT_NATIVE_CI_PASS cases=3'''
    )
    foreach ($missing in $r269Missing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R269_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R269_NATIVE_CI_FAIL_OPEN ' + $missing) }
    }
    $disabledR269 = $nativeFixture.Replace(
        $r269Step,
        ($r269Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabledR269 } catch { $caught = $true }
    if (-not $caught) { throw 'R269_NATIVE_CI_DISABLED_ACCEPTED' }
    Write-Output 'R269_NATIVE_CI_NEGATIVES_PASS cases=8'
    # R269: native fault marker cannot become a PASS through a disabled step,
    # missing command, absent witness or removed top-level throw.
    $r269GpuStep = '      - name: R269 native GPU failure witness differential'
    $r269GpuMissing = @(
        $r269GpuStep
        '          $fault = @(& cargo.exe test --locked --offline --test r256_gpu_fence_trace r269_native_gpu_failure_cannot_hide_behind_complete_success_receipt -- --exact --nocapture --test-threads=1)'
        'R269_GPU_FAULT_WITNESS_NEGATIVES_PASS cases=10'
        '            throw ''R269_NATIVE_GPU_FAULT_CI_FAILED'''
        '          Write-Output ''R269_NATIVE_GPU_FAULT_CI_PASS'''
    )
    foreach ($missing in $r269GpuMissing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R269_GPU_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R269_NATIVE_GPU_FAULT_CI_FAIL_OPEN ' + $missing) }
    }
    $r269GpuDisabled = $nativeFixture.Replace(
        $r269GpuStep,
        ($r269GpuStep + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $r269GpuDisabled } catch { $caught = $true }
    if (-not $caught) { throw 'R269_NATIVE_GPU_FAULT_CI_DISABLED_ACCEPTED' }
    Write-Output 'R269_NATIVE_GPU_FAULT_CI_NEGATIVES_PASS cases=6'
    # R242 test-first: static native CI gates must reject PowerShell early success
    # even when the required command remains as source text in its named step.
    $r242Transfers = @(
        @{ Name = 'before-exit'; Statement = '          exit 0'; After = $false }
        @{ Name = 'nested-if'; Statement = '          if ($true) { exit 0 }'; After = $false }
        @{ Name = 'semicolon-exit'; Statement = '          $null = 1; exit 0'; After = $false }
        @{ Name = 'before-return'; Statement = '          return'; After = $false }
        @{ Name = 'nested-return'; Statement = '          if ($true) { return }'; After = $false }
        @{ Name = 'after-command'; Statement = '          exit 0'; After = $true }
        @{ Name = 'masked-if'; Statement = '          if ($LASTEXITCODE -ne 0) { exit 0 }'; After = $true }
    )
    $r242Rejected = 0
    foreach ($case in $r242Transfers) {
        $replacement = if ($case.After) { $r236Command + [Environment]::NewLine + $case.Statement } else { $case.Statement + [Environment]::NewLine + $r236Command }
        $mutant = $nativeFixture.Replace($r236Command, $replacement)
        if ($mutant -ceq $nativeFixture) { throw 'R242_NATIVE_FIXTURE_NOT_MUTATED' }
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $_.Exception.Message -like 'R242_NATIVE_SCRIPT_EARLY_SUCCESS *' }
        if (-not $caught) { throw ('R242_NATIVE_CONTROL_TRANSFER_ACCEPTED case=' + $case.Name) }
        $r242Rejected++
    }
    # Source strings containing exit/return are not PowerShell control transfers.
    $r242Safe = $nativeFixture.Replace($r236Command, ('          Write-Output ''literal exit 0 and return''' + [Environment]::NewLine + $r236Command))
    Assert-NativeCi $r242Safe
    Write-Output ('R242_NATIVE_AST_CONTROL_TRANSFER_REJECTED cases=' + $r242Rejected + ' literal_control=1')
    # R244 RED: a required command must be a top-level executable assignment.
    # Raw text and a parsed script without exit/return do not establish reachability.
    $r244Mutants = @(
        @{ Name = 'false-branch'; Code = ('          if ($false) {' + [Environment]::NewLine + $r236Command + [Environment]::NewLine + '          }') }
        @{ Name = 'inert-here-string'; Code = ("          `$unused = @'" + [Environment]::NewLine + $r236Command + [Environment]::NewLine + "          '@") }
        @{ Name = 'unused-function'; Code = ('          function NeverCalled {' + [Environment]::NewLine + $r236Command + [Environment]::NewLine + '          }') }
    )
    $r244Rejected = 0
    foreach ($case in $r244Mutants) {
        $mutant = $nativeFixture.Replace($r236Command, $case.Code)
        if ($mutant -ceq $nativeFixture) { throw 'R244_MUTANT_NOT_APPLIED' }
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $_.Exception.Message -like 'R244_NATIVE_REQUIRED_COMMAND_NOT_TOPLEVEL *' }
        if (-not $caught) { throw ('R244_NATIVE_UNREACHABLE_COMMAND_ACCEPTED case=' + $case.Name) }
        $r244Rejected++
    }
    # Control: the original fixture must retain a real top-level invocation.
    Assert-NativeCi $nativeFixture
    Write-Output ('R244_NATIVE_TOPLEVEL_COMMAND_REJECTED cases=' + $r244Rejected + ' positive=1')
    # Both controls must be rejected by Assert-NativeCi, not merely mentioned.
    $r244Marker = "              'R244_FAIL_CLOSED_DIFFERENTIAL_PASS negatives=4 positive=1',"
    $without = $nativeFixture.Replace($r244Marker, '')
    if ($without -ceq $nativeFixture) { throw 'R244_FIXTURE_MARKER_MISSING' }
    $caught = $false
    try { Assert-NativeCi $without } catch { $caught = $true }
    if (-not $caught) { throw 'R244_REMOVED_MARKER_ACCEPTED' }
    $moved = $without.Replace('      - name: Rust format',
                              ($r244Marker + [Environment]::NewLine + '      - name: Rust format'))
    $caught = $false
    try { Assert-NativeCi $moved } catch { $caught = $true }
    if (-not $caught) { throw 'R244_CROSS_STEP_MARKER_ACCEPTED' }
    Write-Output 'R244_NATIVE_CI_MARKER_NEGATIVES_PASS cases=2'
    # R246 test-first: the required native command must not be skipped by an
    # implicit loop control transfer which can exit pwsh successfully.
    $r246Cases = @(
        @{ Name = 'before-break'; Statement = '          break'; After = $false }
        @{ Name = 'before-continue'; Statement = '          continue'; After = $false }
        @{ Name = 'nested-break'; Statement = '          if ($true) { break }'; After = $false }
        @{ Name = 'nested-continue'; Statement = '          if ($true) { continue }'; After = $false }
        @{ Name = 'after-break'; Statement = '          break'; After = $true }
        @{ Name = 'after-continue'; Statement = '          continue'; After = $true }
    )
    $r246Rejected = 0
    foreach ($case in $r246Cases) {
        $replacement = if ($case.After) {
            $r236Command + [Environment]::NewLine + $case.Statement
        } else {
            $case.Statement + [Environment]::NewLine + $r236Command
        }
        $mutant = $nativeFixture.Replace($r236Command, $replacement)
        if ($mutant -ceq $nativeFixture) { throw 'R246_NATIVE_FIXTURE_NOT_MUTATED' }
        $caught = $false
        try { Assert-NativeCi $mutant } catch {
            $caught = $_.Exception.Message -like 'R246_NATIVE_SCRIPT_EARLY_TRANSFER *'
        }
        if (-not $caught) { throw ('R246_NATIVE_CONTROL_TRANSFER_ACCEPTED case=' + $case.Name) }
        $r246Rejected++
    }
    $r246Safe = $nativeFixture.Replace($r236Command, (
        '          Write-Output ''literal break continue''' + [Environment]::NewLine + $r236Command))
    Assert-NativeCi $r246Safe
    Write-Output ('R246_NATIVE_BREAK_CONTINUE_REJECTED cases=' + $r246Rejected + ' literal_control=1')
    Write-Output 'R235_CI_BINDING_NEGATIVES_PASS cases=15'
    Write-Output 'R230_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=9'
    Write-Output 'R233_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=11'
    Write-Output 'R234_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=13'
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

        '(?m)^          pwsh -NoProfile -NonInteractive -File \./tests/r297-gpu-replay-selftest\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE
        '(?m)^          \$probe = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r257-victory-live\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$'
        '(?m)^      - name: R264 public API-set loader first-gap differential$'
        '(?m)^          \$apiSetProbe = @\(& cargo\.exe test --locked --offline --test import_contracts r264_ -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R263 bounded first-gap host export name differential$'
        '(?m)^          \$hostProbe = @\(& cargo\.exe test --locked --offline --test import_contracts r26 -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R261 bounded live DXGI telemetry differential$'
        '(?m)^          \$live = @\(& cargo\.exe test --locked --offline --test r256_gpu_fence_trace r261_ -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R262 sparse PE image header-only native differential$'
        '(?m)^          \$sparse = @\(& cargo\.exe test --locked --offline --test sparse_layout -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R264 Windows sparse virtual memory ownership differential$'
        '(?m)^          \$vm = @\(& cargo\.exe test --locked --offline --test sparse_vm -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R266 sparse PE raw-byte Win32 read-only differential$'
        '(?m)^          \$rawPages = @\(& cargo\.exe test --locked --offline --test sparse_raw_pages -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R268 exact PE Win64 six-argument indirect IAT differential$'
        '(?m)^          \$sixArgs = @\(& cargo\.exe test --locked --offline --test six_arg_import -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R269 fixed PE owned Win64 thread IAT differential$'
        '(?m)^          \$ownedThread = @\(& cargo\.exe test --locked --offline --test owned_thread_import -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R269 native GPU failure witness differential$'
        '(?m)^          \$fault = @\(& cargo\.exe test --locked --offline --test r256_gpu_fence_trace r269_native_gpu_failure_cannot_hide_behind_complete_success_receipt -- --exact --nocapture --test-threads=1\)$'
        '(?m)^      - name: R258 bounded WER fail-fast signature differential$'
        '(?m)^      - name: R260 bounded x64 minidump and CLI differential$'
        '(?m)^          \$wer = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r258-wer-crash\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$'
        '(?m)^      - name: R255 source-bound import contract audit differential$'
        '(?m)^          \$audit = @\(& cargo\.exe test --locked --offline --test import_contracts -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R255 first-uncovered import-coordinate differential$'
        '(?m)^          \$uncovered = @\(& cargo\.exe test --locked --offline --test import_symbols r255_first_non_candidate_location_is_redacted_and_never_admits_guest_code -- --exact --nocapture --test-threads=1\)$'
        '(?m)^      - name: R253 first-hop redacted import coverage differential$'
        '(?m)^          \$firstHop = @\(& cargo\.exe test --locked --offline --test import_symbols r253_first_hop_coverage_is_redacted_and_never_admits_guest_execution -- --exact --nocapture --test-threads=1\)$'
        '(?m)^      - name: R250 native Win64 virtual unwind and SDK layout oracle$',
        '(?m)^          \$layout = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r250-win64-context-layout\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$',
        '(?m)^          \$native = @\(& cargo\.exe test --locked --offline --test import_bridge r250_cli_reconstructs_native_prolog_body_and_epilog -- --nocapture --test-threads=1\)$',
        '(?m)^  windows-native:$',
        '(?m)^    needs: publication-policy$'
        '(?m)^    runs-on: windows-2022$'
        '(?m)^      - name: Exact native source identity$'
        '(?m)^      - name: Rust format$'
        '(?m)^      - name: Strict Rust Clippy$'
        '(?m)^      - name: Native Rust regression tests$'
        '(?m)^      - name: Cross-format Git blob SHA-1 and SHA-256$'
        '(?m)^      - name: Native executable build$'
        '(?m)^      - name: R285 source-bound native metadata CLI admission$'
        '(?m)^          \$coverage = @\(& \$exe coverage \$exe\)$'
        '(?m)^          \$triage = @\(& \$exe triage \$exe\)$'
        '(?m)^          Write-Output ''R285_NATIVE_CLI_SOURCE_BOUNDARY_PASS positives=2 negatives=1''$'
        '(?m)^      - name: R288 fail-closed owner admission mutation negative$'
        '(?m)^          pwsh -NoProfile -NonInteractive -File \./tests/r288-owner-title-admission\.ps1$'
        '(?m)^          if \(\$LASTEXITCODE -ne 0\) \{ throw ''R288_OWNER_ADMISSION_MUTATION_FAILED'' \}$'
        '(?m)^          Write-Output ''R288_OWNER_ADMISSION_MUTATION_CI_PASS''$'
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
        '(?m)^          \$budgetResults = @\(& cargo\.exe test --locked --offline --test work_budget -- --nocapture --test-threads=1\)$',
        '(?m)^      - name: R236 native DXGI budget ABI selftest$',
        '(?m)^          \$observedDxgi = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r236-dxgi-budget\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$',
        '(?m)^      - name: R237 changing DXGI budget admission differential$',
        '(?m)^          \$dynamicResults = @\(& cargo\.exe test --locked --offline --test dxgi_admission -- --nocapture --test-threads=1\)$',
        '(?m)^      - name: R240 native D3D12 copy fence selftest$',
        '(?m)^          \$d3d12Results = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r240-d3d12-lifetime\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$',
        '(?m)^      - name: R271 DXIL source-keyed precompile cache differential$',
        '(?m)^          \$cacheResults = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r271-precompile-cache\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$',
        '(?m)^      - name: R259 native DXIL compute selftest$',
        '(?m)^          \$computeResults = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r259-dxil-compute\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$'
    )
    foreach ($pattern in $required) {
        if ($nativeJob.Value -cnotmatch $pattern) { throw ('R211_NATIVE_CI_INCOMPLETE ' + $pattern) }
    }
    # The four cargo gates must run the exact commands, not an inert step name.
    foreach ($gate in @(
        @{ Name = 'Rust format'; Run = 'cargo fmt --all -- --check' }
        @{ Name = 'Strict Rust Clippy'; Run = 'cargo clippy --workspace --all-targets --locked -- -D warnings' }
        @{ Name = 'Native Rust regression tests'; Run = 'cargo test --workspace --locked -- --test-threads=1' }
        @{ Name = 'Native executable build'; Run = 'cargo build --workspace --locked' }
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
        @{ Name = 'R236 native DXGI budget ABI selftest'; Run = '          $observedDxgi = @(& pwsh -NoProfile -NonInteractive -File ./tests/r236-dxgi-budget.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R237 changing DXGI budget admission differential'; Run = '          $dynamicResults = @(& cargo.exe test --locked --offline --test dxgi_admission -- --nocapture --test-threads=1)' }
        @{ Name = 'R240 native D3D12 copy fence selftest'; Run = '          $d3d12Results = @(& pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R271 DXIL source-keyed precompile cache differential'; Run = '          $cacheResults = @(& pwsh -NoProfile -NonInteractive -File ./tests/r271-precompile-cache.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R259 native DXIL compute selftest'; Run = '          $computeResults = @(& pwsh -NoProfile -NonInteractive -File ./tests/r259-dxil-compute.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R250 native Win64 virtual unwind and SDK layout oracle'; Run = '          $layout = @(& pwsh -NoProfile -NonInteractive -File ./tests/r250-win64-context-layout.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R250 native Win64 virtual unwind and SDK layout oracle'; Run = '          $native = @(& cargo.exe test --locked --offline --test import_bridge r250_cli_reconstructs_native_prolog_body_and_epilog -- --nocapture --test-threads=1)' }
        @{ Name = 'R253 first-hop redacted import coverage differential'; Run = '          $firstHop = @(& cargo.exe test --locked --offline --test import_symbols r253_first_hop_coverage_is_redacted_and_never_admits_guest_execution -- --exact --nocapture --test-threads=1)' }
        @{ Name = 'R255 first-uncovered import-coordinate differential'; Run = '          $uncovered = @(& cargo.exe test --locked --offline --test import_symbols r255_first_non_candidate_location_is_redacted_and_never_admits_guest_code -- --exact --nocapture --test-threads=1)' }
        @{ Name = 'R255 source-bound import contract audit differential'; Run = '          $audit = @(& cargo.exe test --locked --offline --test import_contracts -- --nocapture --test-threads=1)' }
        @{ Name = 'R257 read-only external runtime observer selftest'; Run = '          $probe = @(& pwsh -NoProfile -NonInteractive -File ./tests/r257-victory-live.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R264 public API-set loader first-gap differential'; Run = '          $apiSetProbe = @(& cargo.exe test --locked --offline --test import_contracts r264_ -- --nocapture --test-threads=1)' }
        @{ Name = 'R263 bounded first-gap host export name differential'; Run = '          $hostProbe = @(& cargo.exe test --locked --offline --test import_contracts r26 -- --nocapture --test-threads=1)' }
        @{ Name = 'R261 bounded live DXGI telemetry differential'; Run = '          $live = @(& cargo.exe test --locked --offline --test r256_gpu_fence_trace r261_ -- --nocapture --test-threads=1)' }
        @{ Name = 'R262 sparse PE image header-only native differential'; Run = '          $sparse = @(& cargo.exe test --locked --offline --test sparse_layout -- --nocapture --test-threads=1)' }
        @{ Name = 'R264 Windows sparse virtual memory ownership differential'; Run = '          $vm = @(& cargo.exe test --locked --offline --test sparse_vm -- --nocapture --test-threads=1)' }
        @{ Name = 'R266 sparse PE raw-byte Win32 read-only differential'; Run = '          $rawPages = @(& cargo.exe test --locked --offline --test sparse_raw_pages -- --nocapture --test-threads=1)' }
        @{ Name = 'R268 exact PE Win64 six-argument indirect IAT differential'; Run = '          $sixArgs = @(& cargo.exe test --locked --offline --test six_arg_import -- --nocapture --test-threads=1)' }
        @{ Name = 'R269 fixed PE owned Win64 thread IAT differential'; Run = '          $ownedThread = @(& cargo.exe test --locked --offline --test owned_thread_import -- --nocapture --test-threads=1)' }
        @{ Name = 'R269 native GPU failure witness differential'; Run = '          $fault = @(& cargo.exe test --locked --offline --test r256_gpu_fence_trace r269_native_gpu_failure_cannot_hide_behind_complete_success_receipt -- --exact --nocapture --test-threads=1)' }
        @{ Name = 'R258 bounded WER fail-fast signature differential'; Run = '          $wer = @(& pwsh -NoProfile -NonInteractive -File ./tests/r258-wer-crash.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R260 bounded x64 minidump and CLI differential'; Run = '          $dump = @(& cargo.exe test --locked --offline --test minidump_fault -- --nocapture --test-threads=1)' }
    )) {
        $stepPattern = '(?ms)^      - name: ' + [regex]::Escape($gate.Name) + '\n.*?(?=^      - name:|\z)'
        $step = [regex]::Match($nativeJob.Value, $stepPattern)
        $runPattern = '(?m)^      - name: ' + [regex]::Escape($gate.Name) + '\n        shell: pwsh\n        run: \|\n          \$ErrorActionPreference = ''Stop''$'
        $commandPattern = '(?m)^' + [regex]::Escape($gate.Run) + '$'
        if (-not $step.Success -or $step.Value -cnotmatch $runPattern -or $step.Value -cnotmatch $commandPattern) {
            throw ('R235_NATIVE_STEP_COMMAND_MISPLACED ' + $gate.Name)
        }
        # R242: parse the actual PowerShell run block, not YAML text. A required
        # command being present does not imply it will execute before an exit.
        $marker = "        run: |`n"
        $markerAt = $step.Value.IndexOf($marker, [StringComparison]::Ordinal)
        if ($markerAt -lt 0) { throw ('R242_NATIVE_RUN_BLOCK_MISSING ' + $gate.Name) }
        $payload = $step.Value.Substring($markerAt + $marker.Length)
        $body = [System.Collections.Generic.List[string]]::new()
        foreach ($line in ($payload -split "`n")) {
            if ($line.StartsWith('          ')) {
                [void]$body.Add($line.Substring(10))
            } elseif ([string]::IsNullOrWhiteSpace($line)) {
                [void]$body.Add('')
            } else {
                break # A dedented YAML comment or next property ends the script.
            }
        }
        $tokens = $null
        $parseErrors = $null
        $scriptAst = [System.Management.Automation.Language.Parser]::ParseInput(
            ($body -join "`n"), [ref]$tokens, [ref]$parseErrors)
        if (@($parseErrors).Count -ne 0) {
            throw ('R242_NATIVE_RUN_SCRIPT_UNPARSEABLE ' + $gate.Name + ' reason=' +
                   (@($parseErrors | ForEach-Object { $_.Message }) -join ' | '))
        }
        $transfers = @($scriptAst.FindAll({
            param($node)
            ($node -is [System.Management.Automation.Language.ExitStatementAst]) -or
            ($node -is [System.Management.Automation.Language.ReturnStatementAst])
        }, $true))
        if ($transfers.Count -ne 0) {
            throw ('R242_NATIVE_SCRIPT_EARLY_SUCCESS ' + $gate.Name +
                   ' line=' + $transfers[0].Extent.StartLineNumber)
        }
        # R246: bare break/continue may end a PowerShell step with exit 0.
        # Reject such control transfers, including nested scriptblocks, in
        # these required native CI steps before checking direct command shape.
        $earlyTransfers = @($scriptAst.FindAll({
            param($node)
            ($node -is [System.Management.Automation.Language.BreakStatementAst]) -or
            ($node -is [System.Management.Automation.Language.ContinueStatementAst])
        }, $true))
        if ($earlyTransfers.Count -ne 0) {
            throw ('R246_NATIVE_SCRIPT_EARLY_TRANSFER ' + $gate.Name +
                   ' line=' + $earlyTransfers[0].Extent.StartLineNumber)
        }
        # R271: a top-level native exit + four exact test witnesses must
        # fail closed before reporting a shader precompile success.
        if ($gate.Name -ceq 'R271 DXIL source-keyed precompile cache differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                $_.Extent.Text.Contains('R271_PRECOMPILE_NATIVE_CI_FAILED')
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R271_PRECOMPILE_NATIVE_CI_FAILED')) {
                throw 'R271_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            foreach ($token in @('$LASTEXITCODE', '$cacheResults', '-cnotcontains',
                'R271_DXIL_PRECOMPILE_HIT_MISS_PASS cases=2',
                'R271_DXIL_PRECOMPILE_NO_REWRITE_PASS',
                'R271_DXIL_PRECOMPILE_INVALIDATION_PASS cases=3',
                'R271_DXIL_PRECOMPILE_NEGATIVES_PASS cases=4',
                'R272_SOURCE_PREPROCESSOR_NEGATIVES_PASS cases=2',
                'R279_DXIL_FORGED_DIGEST_MAGIC_NEGATIVE_PASS cases=1',
                'R280_DXBC_CONTAINER_SIZE_NEGATIVE_PASS cases=1',
                'R284_DXBC_PART_BOUNDS_NEGATIVES_PASS cases=2',
                'R285_DXBC_PART_SPAN_NEGATIVES_PASS cases=2',
                'R271_OWNED_TEST_SCRATCH_CLEANED')) {
                if (-not $condition.Contains($token)) {
                    throw ('R271_NATIVE_CI_GUARD_MISSING ' + $token)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R271_PRECOMPILE_NATIVE_CI_PASS'$") {
                throw 'R271_NATIVE_CI_SUCCESS_WITNESS_MISSING'
            }
        }
        # R244: a matching YAML source line is not an executable command.
        # The invocation must be one direct statement of this step's script.
        # Reject unreachable if/function bodies and text inside here-strings.
        $directCalls = @($scriptAst.EndBlock.Statements | Where-Object {
            ($_ -is [System.Management.Automation.Language.AssignmentStatementAst]) -and
            ($_.Extent.Text.Trim() -ceq $gate.Run.Trim())
        })
        if ($directCalls.Count -ne 1) {
            throw ('R244_NATIVE_REQUIRED_COMMAND_NOT_TOPLEVEL ' + $gate.Name)
        }
        if ($gate.Name -ceq 'R253 first-hop redacted import coverage differential') {
            $marker = 'R253_FIRST_HOP_REDACTED_CANDIDATE_PASS positives=1 negatives=2'
            $conditions = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains($marker))
            })
            if ($conditions.Count -ne 1 -or
                -not $conditions[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -or
                -not $conditions[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -or
                $conditions[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $conditions[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $conditions[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R253_NATIVE_FIRST_HOP_ORACLE_FAILED')) {
                throw 'R253_NATIVE_WITNESS_NOT_FAIL_CLOSED'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R253_FIRST_HOP_NATIVE_CI_PASS'$") {
                throw 'R253_NATIVE_SUCCESS_MARKER_MISSING'
            }
        }
        # R257 external process observer: CI must execute synthetic tests.
        # Missing child test or its witness is a failure, not advisory output.
        if ($gate.Name -ceq 'R257 read-only external runtime observer selftest') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R257_OBSERVER_CI_SELFTEST_FAILED'))
            })
            if ($guards.Count -ne 1 -or
                $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                -not ($guards[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('$probe') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R257_NATIVE_OBSERVER_CONTRACT_PASS cases=5')) -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R257_OBSERVER_CI_NOT_FAIL_CLOSED'
            }
        }
        if ($gate.Name -ceq 'R255 first-uncovered import-coordinate differential') {
            $marker = 'R255_FIRST_NON_CANDIDATE_DIFFERENTIAL_PASS cases=5'
            $conditions = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains($marker))
            })
            if ($conditions.Count -ne 1 -or
                -not $conditions[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -or
                -not $conditions[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -or
                $conditions[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $conditions[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $conditions[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R255_NATIVE_FIRST_DIFFERENCE_FAILED')) {
                throw 'R255_NATIVE_WITNESS_NOT_FAIL_CLOSED'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R255_FIRST_UNCOVERED_NATIVE_CI_PASS'$") {
                throw 'R255_NATIVE_SUCCESS_MARKER_MISSING'
            }
        }
        # R258: WER parser uses synthetic input only. Require a checked,
        # top-level child-process exit and the exact bounded report witness.
        if ($gate.Name -ceq 'R258 bounded WER fail-fast signature differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R258_WER_CI_DIFFERENTIAL_FAILED'))
            })
            if ($guards.Count -ne 1 -or
                $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                -not ($guards[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('$wer') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R258_NATIVE_WER_CONTRACT_PASS cases=9')) -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R258_WER_NATIVE_CI_NOT_FAIL_CLOSED'
            }
        }
        # R261: the actual native Rust test must emit two assertions and
        # its failure must be a top-level throw, not advisory stdout.
        if ($gate.Name -ceq 'R261 bounded live DXGI telemetry differential') {
            $conditions = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R261_GPU_LIVE_CI_FAILED'))
            })
            if ($conditions.Count -ne 1 -or
                $conditions[0].Clauses.Count -ne 1 -or
                $null -ne $conditions[0].ElseClause -or
                -not ($conditions[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -and
                      $conditions[0].Clauses[0].Item1.Extent.Text.Contains('$live') -and
                      $conditions[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $conditions[0].Clauses[0].Item1.Extent.Text.Contains('R261_LIVE_DXGI_FIELDS_REJECTED cases=4') -and
                      $conditions[0].Clauses[0].Item1.Extent.Text.Contains('R261_LIVE_OVERBUDGET_ALLOWED cases=1')) -or
                $conditions[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $conditions[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R261_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R261_GPU_LIVE_NATIVE_CI_PASS'$") {
                throw 'R261_NATIVE_SUCCESS_MARKER_MISSING'
            }
        }
        # R264: public API-set lookup is advisory only. Require actual native
        # execution, exact witnesses and a top-level fail-closed throw.
        if ($gate.Name -ceq 'R264 public API-set loader first-gap differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R264_APISET_NATIVE_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R264_APISET_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            foreach ($requiredToken in @('$LASTEXITCODE', '$apiSetProbe', '-notlike',
                'R264_SINGLE_SCAN_FIRST_GAP_PASS',
                'R264_APISET_LOADER_NAME_ONLY_PASS',
                'R264_V110_PUBLIC_APISET_LOADER_PASS',
                'R264_APISET_CASE_MODULE_ORDINAL_NEGATIVES_PASS cases=4',
                'R264_CORRUPT_IAT_NO_PARTIAL_OBSERVATION_PASS')) {
                if (-not $condition.Contains($requiredToken)) {
                    throw ('R264_APISET_NATIVE_CI_GUARD_MISSING ' + $requiredToken)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R264_APISET_NATIVE_CI_PASS'$") {
                throw 'R264_APISET_NATIVE_CI_SUCCESS_MARKER_MISSING'
            }
        }
        # R263: required native host-name probe must actually execute, fail on
        # child nonzero or any missing positive/negative witness, and throw.
        if ($gate.Name -ceq 'R263 bounded first-gap host export name differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R263_HOST_NAME_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R263_NATIVE_HOST_NAME_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            foreach ($requiredToken in @('$LASTEXITCODE', '$hostProbe', '-notlike',
                'R263_PUBLIC_HOST_NAME_ONLY_PASS',
                'R263_WRONG_CASE_MODULE_ORDINAL_REJECTED cases=3',
                'R263_LATE_CORRUPT_IAT_NO_RECEIPT_PASS',
                'R264_SINGLE_VALIDATED_IMPORT_PASS',
                'R264_LATE_INVALID_IAT_NO_ADVISORY_PASS')) {
                if (-not $condition.Contains($requiredToken)) {
                    throw ('R263_NATIVE_HOST_NAME_GUARD_MISSING ' + $requiredToken)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R263_FIRST_GAP_HOST_NAME_CI_PASS'$") {
                throw 'R263_NATIVE_HOST_NAME_SUCCESS_MARKER_MISSING'
            }
        }
        # R260: checked native x64 synthetic dump/CLI test must execute.
        # Validate an enabled top-level native child exit and all three
        # independent witness markers; YAML text alone is insufficient.
        if ($gate.Name -ceq 'R260 bounded x64 minidump and CLI differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R260_MINIDUMP_CI_DIFFERENTIAL_FAILED'))
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R260_MINIDUMP_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            foreach ($requiredMarker in @('$LASTEXITCODE', '$dump', '-notlike',
                'R260_MINIDUMP_SYNTHETIC_PASS cases=9 negatives=8',
                'R260_MINIDUMP_CLI_ROUNDTRIP_PASS',
                'R260_MINIDUMP_CLI_BAD_MAGIC_REJECTED_PASS')) {
                if (-not $condition.Contains($requiredMarker)) {
                    throw ('R260_MINIDUMP_NATIVE_GUARD_MISSING ' + $requiredMarker)
                }
            }
        }
        # R266: source-bind native raw-page materialization to four exact
        # hardware-executed witnesses and a top-level failure guard.
        if ($gate.Name -ceq 'R266 sparse PE raw-byte Win32 read-only differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R266_NATIVE_RAW_PAGE_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or
                $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                -not ($guards[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('$rawPages') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R266_RAW_PAGE_ORACLE_PASS reserved=201326592 committed=12288 pages=3 guest_executed=0') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R266_FILE_METADATA_NEGATIVES_PASS cases=5') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R266_PAGE_PRECOMMIT_NEGATIVES_PASS cases=7') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R266_PAGE_COPY_RELEASE_PASS cycles=64 guest_executed=0')) -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R266_NATIVE_RAW_PAGE_CI_FAILED')) {
                throw 'R266_NATIVE_RAW_PAGE_CI_NOT_FAIL_CLOSED'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R266_NATIVE_RAW_PAGE_CI_PASS cases=4'$") {
                throw 'R266_NATIVE_RAW_PAGE_CI_WITNESS_MISSING'
            }
        }
        # R268: machine-code Win64 six-argument native execution must be
        # top-level, exit-checked and bound to all three independent witnesses.
        if ($gate.Name -ceq 'R268 exact PE Win64 six-argument indirect IAT differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R268_SIX_ARG_NATIVE_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R268_SIX_ARG_NATIVE_CI_FAILED')) {
                throw 'R268_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            # Exact harness lines, not wildcard substrings: cases=100 must
            # never satisfy a cases=10 witness on a green cargo invocation.
            foreach ($requiredMarker in @(
                '$LASTEXITCODE -ne 0',
                '($sixArgs -cnotcontains ''test r268_six_win64_arguments_survive_indirect_iat_call ... R268_SIX_ARG_IAT_NATIVE_PASS cases=10'')',
                '($sixArgs -cnotcontains ''test r268_nonallowlisted_machine_and_import_mutations_are_rejected ... R268_SIX_ARG_MUTANTS_REJECTED cases=12'')',
                '($sixArgs -cnotcontains ''test r268_repeat_native_wx_iat_and_unwind_lifetimes ... R268_SIX_ARG_LIFETIME_PASS iterations=32'')'
            )) {
                if (-not $condition.Contains($requiredMarker)) {
                    throw ('R269_NATIVE_CI_EXACT_WITNESS_MISSING ' + $requiredMarker)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R268_SIX_ARG_CI_PASS cases=3'$") {
                throw 'R268_NATIVE_CI_SUCCESS_MARKER_MISSING'
            }
        }
        # R269: enforce exit and all three witnesses on the same top-level
        # failing branch, not merely a positive marker in a log comment.
        if ($gate.Name -ceq 'R269 fixed PE owned Win64 thread IAT differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R269_OWNED_THREAD_IAT_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R269_OWNED_THREAD_IAT_CI_FAILED')) {
                throw 'R269_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            foreach ($marker in @(
                '$LASTEXITCODE', '$ownedThread', '-notlike',
                'R269_GUEST_IAT_OWNED_THREAD_PASS cases=4',
                'R269_GUEST_IAT_NEGATIVES_PASS cases=15',
                'R269_GUEST_IAT_THREAD_LIFETIME_PASS iterations=32'
            )) {
                if (-not $condition.Contains($marker)) {
                    throw ('R269_NATIVE_CI_REQUIRED_MARKER_MISSING ' + $marker)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R269_OWNED_THREAD_IAT_NATIVE_CI_PASS cases=3'$") {
                throw 'R269_NATIVE_CI_SUCCESS_MARKER_MISSING'
            }
        }
        # R269: native GPU fault evidence must be a top-level, fail-closed
        # test with an exit check and its exact negative witness.
        if ($gate.Name -ceq 'R269 native GPU failure witness differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R269_NATIVE_GPU_FAULT_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R269_NATIVE_GPU_FAULT_CI_FAILED')) {
                throw 'R269_NATIVE_GPU_FAULT_CI_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            foreach ($token in @('$LASTEXITCODE', '$fault', '-notlike',
                'R269_GPU_FAULT_WITNESS_NEGATIVES_PASS cases=10')) {
                if (-not $condition.Contains($token)) {
                    throw ('R269_GPU_FAULT_CI_GUARD_MISSING ' + $token)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R269_NATIVE_GPU_FAULT_CI_PASS'$") {
                throw 'R269_GPU_FAULT_CI_WITNESS_MISSING'
            }
        }
        # R264: source-bind all four native OS page-state witnesses to an
        # actual top-level guard that throws on native failure or missing output.
        if ($gate.Name -ceq 'R264 Windows sparse virtual memory ownership differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R264_SPARSE_VM_NATIVE_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or
                $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                -not ($guards[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('$vm') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R264_VIRTUAL_RESERVE_SELECTIVE_COMMIT_PASS reserved=201326592 committed=8192') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R264_PRECOMMIT_FAIL_CLOSED_PASS negatives=7') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R264_MALFORMED_RESERVATION_REJECTED cases=5') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R264_RELEASE_CYCLES_PASS cycles=32 guest_executed=0')) -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R264_SPARSE_VM_NATIVE_CI_FAILED')) {
                throw 'R264_SPARSE_VM_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R264_SPARSE_VM_NATIVE_CI_PASS cases=4'$") {
                throw 'R264_SPARSE_VM_SUCCESS_MARKER_MISSING'
            }
        }
        # R262: the native Rust executable test must run and report four
        # unique observations before a source-bound CI success witness.
        if ($gate.Name -ceq 'R262 sparse PE image header-only native differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R262_SPARSE_NATIVE_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or
                $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                -not ($guards[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('$sparse') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R262_LARGE_LAYOUT_CLI_PASS') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R262_SPARSE_NEGATIVES_PASS cases=7') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R262_HEADER_ONLY_PLAN_PASS file_virtual=1073741824 header_read_limit=2048') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R262_REORDERED_NONOVERLAP_PASS')) -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R262_SPARSE_NATIVE_CI_FAILED')) {
                throw 'R262_SPARSE_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R262_SPARSE_NATIVE_CI_PASS cases=4'$") {
                throw 'R262_SPARSE_SUCCESS_MARKER_MISSING'
            }
        }
        # R255: audit witnesses must come from one directly executed test,
        # with nonzero native exit or absent result causing a top-level throw.
        if ($gate.Name -ceq 'R255 source-bound import contract audit differential') {
            $r255Markers = @(
                'R253_CONTRACT_FIRST_GAP_CLI_PASS'
                'R253_LATE_INVALID_ORDINAL_NO_PARTIAL_RECEIPT_PASS'
                'R253_DLL_CASE_AND_SYMBOL_CASE_DIFFERENTIAL_PASS'
                'R253_MALFORMED_IAT_NO_PARTIAL_RECEIPT_PASS'
                'R253_SHARED_PARSER_DIFFERENTIAL_PASS positives=2 negatives=2'
                'R256_APISET_BOOST_FIRST_IMPORT_PASS'
                'R256_APISET_CASE_VERSION_DIFFERENTIAL_PASS'
                'R256_ALL_KNOWN_APISET_STILL_NO_BOOT_PASS'
                'R256_APISET_ORDINAL_NO_INFERRED_NAME_PASS'
                'R256_APISET_LATE_INVALID_NO_PARTIAL_REPORT_PASS'
                'R257_APISET_PID_TID_SHARED_FIRST_HOP_PASS'
                'R257_APISET_PID_TID_NEGATIVES_PASS'
            )
            $assignments = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.AssignmentStatementAst]) -and
                ($_.Left.Extent.Text -ceq '$r255ExpectedMarkers')
            })
            if ($assignments.Count -ne 1) { throw 'R255_MARKER_SET_NOT_TOPLEVEL' }
            foreach ($marker in $r255Markers) {
                if (-not $assignments[0].Extent.Text.Contains("'" + $marker + "'")) {
                    throw ('R255_REQUIRED_MARKER_MISSING ' + $marker)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R256_APISET_TYPED_CONTRACT_CI_PASS cases=5'$") {
                throw 'R256_NATIVE_SUCCESS_MARKER_MISSING'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R257_APISET_PID_TID_CI_PASS cases=2'$") {
                throw 'R257_NATIVE_SUCCESS_MARKER_MISSING'
            }
            $nativeExit = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R255_IMPORT_CONTRACT_NATIVE_TEST_FAILED'))
            })
            if ($nativeExit.Count -ne 1 -or
                $nativeExit[0].Clauses.Count -ne 1 -or
                $null -ne $nativeExit[0].ElseClause -or
                $nativeExit[0].Clauses[0].Item1.Extent.Text -cnotmatch '\$LASTEXITCODE\s+-ne\s+0' -or
                $nativeExit[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $nativeExit[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R255_NATIVE_EXIT_NOT_FAIL_CLOSED'
            }
            $loops = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.ForEachStatementAst]) -and
                ($_.Extent.Text.Contains('foreach ($marker in $r255ExpectedMarkers)'))
            })
            if ($loops.Count -ne 1 -or $loops[0].Body.Statements.Count -ne 1 -or
                $loops[0].Body.Statements[0] -isnot [System.Management.Automation.Language.IfStatementAst]) {
                throw 'R255_MARKER_LOOP_NOT_TOPLEVEL'
            }
            $markerIf = $loops[0].Body.Statements[0]
            if ($markerIf.Clauses.Count -ne 1 -or
                $null -ne $markerIf.ElseClause -or
                -not ($markerIf.Clauses[0].Item1.Extent.Text.Contains('$audit') -and
                      $markerIf.Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $markerIf.Clauses[0].Item1.Extent.Text.Contains('$marker')) -or
                $markerIf.Clauses[0].Item2.Statements.Count -ne 1 -or
                $markerIf.Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $markerIf.Clauses[0].Item2.Statements[0].Extent.Text.Contains('R255_IMPORT_CONTRACT_WITNESS_MISSING')) {
                throw 'R255_MARKER_MISSING_NOT_FAIL_CLOSED'
            }
        }
        # R252: the R250 marker check must run at the top level of the
        # exact R234 native Windows step, after the real integration command.
        if ($gate.Name -ceq 'R234 fixed Win64 synthetic IAT callback differential') {
            $r250Markers = @(
                'R250_TWO_IMPORT_WIN64_ABI_PASS cases=6'
                'R250_TWO_IMPORT_MUTANTS_REJECTED cases=15'
                'R250_CLI_TWO_IMPORT_PASS positives=6 negatives=5'
                'R250_WIN32_HOST_IAT_NATIVE_PASS'
                'R250_HOST_IMPORT_MUTANTS_REJECTED cases=8'
                'R250_WIN32_HOST_IAT_CLI_PASS positives=1 negatives=2'
                'R250_NAMED_PID_HOST_ABI_PASS cases=6 negatives=8'
                'R250_CLI_PID_HOST_IAT_PASS positives=4 negatives=4'
            )
            $assignments = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.AssignmentStatementAst]) -and
                ($_.Left.Extent.Text -ceq '$r250ExpectedMarkers')
            })
            if ($assignments.Count -ne 1) {
                throw 'R252_R250_MARKER_ASSIGNMENT_NOT_TOPLEVEL'
            }
            foreach ($marker in $r250Markers) {
                if (-not $assignments[0].Extent.Text.Contains("'" + $marker + "'")) {
                    throw ('R252_R250_MARKER_MISSING ' + $marker)
                }
            }
            $loops = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.ForEachStatementAst]) -and
                ($_.Extent.Text.Contains('foreach ($marker in $r250ExpectedMarkers)')) -and
                ($_.Extent.Text.Contains('$bridgeResults')) -and
                ($_.Extent.Text.Contains('R250_REQUIRED_MARKER_MISSING'))
            })
            if ($loops.Count -ne 1) {
                throw 'R252_R250_ASSERTION_NOT_TOPLEVEL'
            }
            $loopBody = @($loops[0].Body.Statements)
            if ($loopBody.Count -ne 1 -or
                $loopBody[0] -isnot [System.Management.Automation.Language.IfStatementAst]) {
                throw 'R252_R250_IF_CHECK_NOT_DIRECT'
            }
            $ifAst = $loopBody[0]
            if ($ifAst.Clauses.Count -ne 1 -or $null -ne $ifAst.ElseClause) {
                throw 'R252_R250_IF_BRANCH_CHANGED'
            }
            $condition = $ifAst.Clauses[0].Item1.Extent.Text
            if (-not ($condition.Contains('$bridgeResults') -and
                      $condition.Contains('-notlike') -and
                      $condition.Contains('$marker'))) {
                throw 'R252_R250_CONDITION_CHANGED'
            }
            $ifBody = @($ifAst.Clauses[0].Item2.Statements)
            if ($ifBody.Count -ne 1 -or
                $ifBody[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $ifBody[0].Extent.Text.Contains('R250_REQUIRED_MARKER_MISSING')) {
                throw 'R252_R250_THROW_MISSING'
            }

            # R259: two new native execution witnesses must be produced by
            # the direct R234 bridge command and asserted in its own script.
            $r259Required = @(
                'R259_APISET_NATIVE_TWO_IMPORT_PASS'
                'R259_APISET_NEGATIVE_PASS mutants=7 oversized=1'
                'R259_APISET_LIFETIMES_PASS serial=256 parallel=256'
            )
            $r259Sets = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.AssignmentStatementAst]) -and
                ($_.Left.Extent.Text -ceq '$r259ExpectedMarkers')
            })
            if ($r259Sets.Count -ne 1) { throw 'R259_MARKER_ASSIGNMENT_NOT_TOPLEVEL' }
            foreach ($marker in $r259Required) {
                if (-not $r259Sets[0].Extent.Text.Contains("'" + $marker + "'")) {
                    throw ('R259_REQUIRED_MARKER_NOT_IN_SET ' + $marker)
                }
            }
            $r259Loops = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.ForEachStatementAst]) -and
                ($_.Extent.Text.Contains('foreach ($marker in $r259ExpectedMarkers)'))
            })
            if ($r259Loops.Count -ne 1 -or
                $r259Loops[0].Body.Statements.Count -ne 1 -or
                $r259Loops[0].Body.Statements[0] -isnot [System.Management.Automation.Language.IfStatementAst]) {
                throw 'R259_REQUIRED_LOOP_NOT_TOPLEVEL'
            }
            $r259If = $r259Loops[0].Body.Statements[0]
            if ($r259If.Clauses.Count -ne 1 -or $null -ne $r259If.ElseClause -or
                -not ($r259If.Clauses[0].Item1.Extent.Text.Contains('$bridgeResults') -and
                      $r259If.Clauses[0].Item1.Extent.Text.Contains('$marker') -and
                      $r259If.Clauses[0].Item1.Extent.Text.Contains('-notlike')) -or
                $r259If.Clauses[0].Item2.Statements.Count -ne 1 -or
                $r259If.Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $r259If.Clauses[0].Item2.Statements[0].Extent.Text.Contains('R259_REQUIRED_MARKER_MISSING')) {
                throw 'R259_MARKER_GATE_NOT_FAIL_CLOSED'
            }
            $r259Success = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_.Extent.Text.Trim() -ceq "Write-Output 'R259_APISET_NATIVE_CI_PASS cases=3'")
            })
            if ($r259Success.Count -ne 1) { throw 'R259_SUCCESS_WITNESS_NOT_TOPLEVEL' }
        }
    }
    # R244 must be checked in the same enabled R240 native compile/run step.
    $fenceStep = [regex]::Match($nativeJob.Value, '(?ms)^      - name: R240 native D3D12 copy fence selftest\n.*?(?=^      - name:|\z)')
    $fenceMarker = '              ''R244_FAIL_CLOSED_DIFFERENTIAL_PASS negatives=4 positive=1'','
    if (-not $fenceStep.Success -or -not @($fenceStep.Value.Split([char]10) | Where-Object { $_ -ceq $fenceMarker }).Count) {
        throw 'R244_FAIL_CLOSED_MARKER_NOT_BOUND_TO_NATIVE_GATE'
    }
    $r250Step = [regex]::Match($nativeJob.Value, '(?ms)^      - name: R250 native Win64 virtual unwind and SDK layout oracle\n.*?(?=^      - name:|\z)')
    if (-not $r250Step.Success -or
        $r250Step.Value -cnotmatch "(?m)^          Write-Output 'R250_NATIVE_UNWIND_CI_PASS'$") {
        throw 'R250_NATIVE_WITNESS_NOT_BOUND_TO_STEP'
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
        'on:'
        '  push:'
        '    branches: [main]'
        '  pull_request:'
        '    branches: [main]'
        '  workflow_dispatch:'
        '  windows-native:'
        '    needs: publication-policy'
        '    runs-on: windows-2022'
        '      - name: Exact native source identity'
        '      - name: Rust format'
        '        run: cargo fmt --all -- --check'
        '      - name: Strict Rust Clippy'
        '        run: cargo clippy --workspace --all-targets --locked -- -D warnings'
        '      - name: Native Rust regression tests'
        '        run: cargo test --workspace --locked -- --test-threads=1'
        '      - name: Cross-format Git blob SHA-1 and SHA-256'
        '      - name: Native executable build'
        '        run: cargo build --workspace --locked'
        '      - name: R285 source-bound native metadata CLI admission'
        '        shell: pwsh'
        '        run: |'
        '          $coverage = @(& $exe coverage $exe)'
        '          $triage = @(& $exe triage $exe)'
        '          Write-Output ''R285_NATIVE_CLI_SOURCE_BOUNDARY_PASS positives=2 negatives=1'''
        '      - name: R288 fail-closed owner admission mutation negative'
        '        shell: pwsh'
        '        run: |'
        '          pwsh -NoProfile -NonInteractive -File ./tests/r288-owner-title-admission.ps1'
        '          if ($LASTEXITCODE -ne 0) { throw ''R288_OWNER_ADMISSION_MUTATION_FAILED'' }'
        '          Write-Output ''R288_OWNER_ADMISSION_MUTATION_CI_PASS'''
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
        '          $r250ExpectedMarkers = @('
        '              ''R250_TWO_IMPORT_WIN64_ABI_PASS cases=6'','
        '              ''R250_TWO_IMPORT_MUTANTS_REJECTED cases=15'','
        '              ''R250_CLI_TWO_IMPORT_PASS positives=6 negatives=5'','
        '              ''R250_WIN32_HOST_IAT_NATIVE_PASS'','
        '              ''R250_HOST_IMPORT_MUTANTS_REJECTED cases=8'','
        '              ''R250_WIN32_HOST_IAT_CLI_PASS positives=1 negatives=2'','
        '              ''R250_NAMED_PID_HOST_ABI_PASS cases=6 negatives=8'','
        '              ''R250_CLI_PID_HOST_IAT_PASS positives=4 negatives=4'''
        '          )'
        '          foreach ($marker in $r250ExpectedMarkers) {'
        '            if (($bridgeResults -join "`n") -notlike (''*'' + $marker + ''*'')) {'
        '              throw (''R250_REQUIRED_MARKER_MISSING '' + $marker)'
        '            }'
        '          }'
        '          $r259ExpectedMarkers = @('
        '              ''R259_APISET_NATIVE_TWO_IMPORT_PASS'','
        '              ''R259_APISET_NEGATIVE_PASS mutants=7 oversized=1'','
        '              ''R259_APISET_LIFETIMES_PASS serial=256 parallel=256'''
        '          )'
        '          foreach ($marker in $r259ExpectedMarkers) {'
        '            if (($bridgeResults -join [Environment]::NewLine) -notlike (''*'' + $marker + ''*'')) {'
        '              throw (''R259_REQUIRED_MARKER_MISSING '' + $marker)'
        '            }'
        '          }'
        '          Write-Output ''R259_APISET_NATIVE_CI_PASS cases=3'''
        '      - name: R235 bounded host work budget differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $budgetResults = @(& cargo.exe test --locked --offline --test work_budget -- --nocapture --test-threads=1)'
        '      - name: R236 native DXGI budget ABI selftest'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $observedDxgi = @(& pwsh -NoProfile -NonInteractive -File ./tests/r236-dxgi-budget.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '      - name: R237 changing DXGI budget admission differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $dynamicResults = @(& cargo.exe test --locked --offline --test dxgi_admission -- --nocapture --test-threads=1)'
        '      - name: R240 native D3D12 copy fence selftest'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $d3d12Results = @(& pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '          $r244ExpectedMarkers = @('
        '              ''R244_FAIL_CLOSED_DIFFERENTIAL_PASS negatives=4 positive=1'','
        '              ''R240_NATIVE_D3D12_CI_SELFTEST_PASS'''
        '          )'
        '      - name: R271 DXIL source-keyed precompile cache differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $cacheResults = @(& pwsh -NoProfile -NonInteractive -File ./tests/r271-precompile-cache.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '          if ($LASTEXITCODE -ne 0 -or $cacheResults -cnotcontains ''R271_DXIL_PRECOMPILE_HIT_MISS_PASS cases=2'' -or $cacheResults -cnotcontains ''R271_DXIL_PRECOMPILE_NO_REWRITE_PASS'' -or $cacheResults -cnotcontains ''R271_DXIL_PRECOMPILE_INVALIDATION_PASS cases=3'' -or $cacheResults -cnotcontains ''R271_DXIL_PRECOMPILE_NEGATIVES_PASS cases=4'' -or $cacheResults -cnotcontains ''R272_SOURCE_PREPROCESSOR_NEGATIVES_PASS cases=2'' -or $cacheResults -cnotcontains ''R279_DXIL_FORGED_DIGEST_MAGIC_NEGATIVE_PASS cases=1'' -or $cacheResults -cnotcontains ''R280_DXBC_CONTAINER_SIZE_NEGATIVE_PASS cases=1'' -or $cacheResults -cnotcontains ''R284_DXBC_PART_BOUNDS_NEGATIVES_PASS cases=2'' -or $cacheResults -cnotcontains ''R285_DXBC_PART_SPAN_NEGATIVES_PASS cases=2'' -or $cacheResults -cnotcontains ''R271_OWNED_TEST_SCRATCH_CLEANED'') {'
        '            throw ''R271_PRECOMPILE_NATIVE_CI_FAILED'''
        '          }'
        '          $cacheResults | ForEach-Object { Write-Output $_ }'
        '          Write-Output ''R271_PRECOMPILE_NATIVE_CI_PASS'''
        '      - name: R259 native DXIL compute selftest'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $computeResults = @(& pwsh -NoProfile -NonInteractive -File ./tests/r259-dxil-compute.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '      - name: R250 native Win64 virtual unwind and SDK layout oracle'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $layout = @(& pwsh -NoProfile -NonInteractive -File ./tests/r250-win64-context-layout.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '          $native = @(& cargo.exe test --locked --offline --test import_bridge r250_cli_reconstructs_native_prolog_body_and_epilog -- --nocapture --test-threads=1)'
        '          Write-Output ''R250_NATIVE_UNWIND_CI_PASS'''
        '      - name: R253 first-hop redacted import coverage differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $firstHop = @(& cargo.exe test --locked --offline --test import_symbols r253_first_hop_coverage_is_redacted_and_never_admits_guest_execution -- --exact --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($firstHop -join "`n") -notlike ''*R253_FIRST_HOP_REDACTED_CANDIDATE_PASS positives=1 negatives=2*'')) {'
        '            throw ''R253_NATIVE_FIRST_HOP_ORACLE_FAILED'''
        '          }'
        '          Write-Output ''R253_FIRST_HOP_NATIVE_CI_PASS'''
        '      - name: R255 first-uncovered import-coordinate differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $uncovered = @(& cargo.exe test --locked --offline --test import_symbols r255_first_non_candidate_location_is_redacted_and_never_admits_guest_code -- --exact --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($uncovered -join "`n") -notlike ''*R255_FIRST_NON_CANDIDATE_DIFFERENTIAL_PASS cases=5*'')) {'
        '            throw ''R255_NATIVE_FIRST_DIFFERENCE_FAILED'''
        '          }'
        '          Write-Output ''R255_FIRST_UNCOVERED_NATIVE_CI_PASS'''
        '      - name: R255 source-bound import contract audit differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $audit = @(& cargo.exe test --locked --offline --test import_contracts -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0) { throw ''R255_IMPORT_CONTRACT_NATIVE_TEST_FAILED'' }'
        '          $r255ExpectedMarkers = @('
        '              ''R253_CONTRACT_FIRST_GAP_CLI_PASS'','
        '              ''R253_LATE_INVALID_ORDINAL_NO_PARTIAL_RECEIPT_PASS'','
        '              ''R253_DLL_CASE_AND_SYMBOL_CASE_DIFFERENTIAL_PASS'','
        '              ''R253_MALFORMED_IAT_NO_PARTIAL_RECEIPT_PASS'','
        '              ''R253_SHARED_PARSER_DIFFERENTIAL_PASS positives=2 negatives=2'','
        '              ''R256_APISET_BOOST_FIRST_IMPORT_PASS'','
        '              ''R256_APISET_CASE_VERSION_DIFFERENTIAL_PASS'','
        '              ''R256_ALL_KNOWN_APISET_STILL_NO_BOOT_PASS'','
        '              ''R256_APISET_ORDINAL_NO_INFERRED_NAME_PASS'','
        '              ''R256_APISET_LATE_INVALID_NO_PARTIAL_REPORT_PASS'','
        '              ''R257_APISET_PID_TID_SHARED_FIRST_HOP_PASS'','
        '              ''R257_APISET_PID_TID_NEGATIVES_PASS'''
        '          )'
        '          foreach ($marker in $r255ExpectedMarkers) {'
        '            if (($audit -join "`n") -notlike (''*'' + $marker + ''*'')) {'
        '              throw (''R255_IMPORT_CONTRACT_WITNESS_MISSING '' + $marker)'
        '            }'
        '          }'
        '          Write-Output ''R255_IMPORT_CONTRACT_CI_PASS cases=5'''
        '          Write-Output ''R256_APISET_TYPED_CONTRACT_CI_PASS cases=5'''
        '          Write-Output ''R257_APISET_PID_TID_CI_PASS cases=2'''
        '      - name: R257 read-only external runtime observer selftest'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $probe = @(& pwsh -NoProfile -NonInteractive -File ./tests/r257-victory-live.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '          if ($LASTEXITCODE -ne 0 -or (($probe -join "`n") -notlike ''*R257_NATIVE_OBSERVER_CONTRACT_PASS cases=5*'')) {'
        '            throw ''R257_OBSERVER_CI_SELFTEST_FAILED'''
        '          }'
        '      - name: R264 public API-set loader first-gap differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $apiSetProbe = @(& cargo.exe test --locked --offline --test import_contracts r264_ -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($apiSetProbe -join [Environment]::NewLine) -notlike ''*R264_SINGLE_SCAN_FIRST_GAP_PASS*'') -or (($apiSetProbe -join [Environment]::NewLine) -notlike ''*R264_APISET_LOADER_NAME_ONLY_PASS*'') -or (($apiSetProbe -join [Environment]::NewLine) -notlike ''*R264_V110_PUBLIC_APISET_LOADER_PASS*'') -or (($apiSetProbe -join [Environment]::NewLine) -notlike ''*R264_APISET_CASE_MODULE_ORDINAL_NEGATIVES_PASS cases=4*'') -or (($apiSetProbe -join [Environment]::NewLine) -notlike ''*R264_CORRUPT_IAT_NO_PARTIAL_OBSERVATION_PASS*'')) {'
        '            throw ''R264_APISET_NATIVE_CI_FAILED'''
        '          }'
        '          Write-Output ''R264_APISET_NATIVE_CI_PASS'''
        '      - name: R263 bounded first-gap host export name differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $hostProbe = @(& cargo.exe test --locked --offline --test import_contracts r26 -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($hostProbe -join [Environment]::NewLine) -notlike ''*R263_PUBLIC_HOST_NAME_ONLY_PASS*'') -or (($hostProbe -join [Environment]::NewLine) -notlike ''*R263_WRONG_CASE_MODULE_ORDINAL_REJECTED cases=3*'') -or (($hostProbe -join [Environment]::NewLine) -notlike ''*R263_LATE_CORRUPT_IAT_NO_RECEIPT_PASS*'') -or (($hostProbe -join [Environment]::NewLine) -notlike ''*R264_SINGLE_VALIDATED_IMPORT_PASS*'') -or (($hostProbe -join [Environment]::NewLine) -notlike ''*R264_LATE_INVALID_IAT_NO_ADVISORY_PASS*'')) {'
        '            throw ''R263_HOST_NAME_CI_FAILED'''
        '          }'
        '          Write-Output ''R263_FIRST_GAP_HOST_NAME_CI_PASS'''
        '      - name: R261 bounded live DXGI telemetry differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $live = @(& cargo.exe test --locked --offline --test r256_gpu_fence_trace r261_ -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($live -join "`n") -notlike ''*R261_LIVE_DXGI_FIELDS_REJECTED cases=4*'') -or (($live -join "`n") -notlike ''*R261_LIVE_OVERBUDGET_ALLOWED cases=1*'')) {'
        '            throw ''R261_GPU_LIVE_CI_FAILED'''
        '          }'
        '          Write-Output ''R261_GPU_LIVE_NATIVE_CI_PASS'''
        '      - name: R262 sparse PE image header-only native differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $sparse = @(& cargo.exe test --locked --offline --test sparse_layout -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($sparse -join [Environment]::NewLine) -notlike ''*R262_LARGE_LAYOUT_CLI_PASS*'') -or (($sparse -join [Environment]::NewLine) -notlike ''*R262_SPARSE_NEGATIVES_PASS cases=7*'') -or (($sparse -join [Environment]::NewLine) -notlike ''*R262_HEADER_ONLY_PLAN_PASS file_virtual=1073741824 header_read_limit=2048*'') -or (($sparse -join [Environment]::NewLine) -notlike ''*R262_REORDERED_NONOVERLAP_PASS*'')) {'
        '            throw ''R262_SPARSE_NATIVE_CI_FAILED'''
        '          }'
        '          Write-Output ''R262_SPARSE_NATIVE_CI_PASS cases=4'''
        '      - name: R264 Windows sparse virtual memory ownership differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $vm = @(& cargo.exe test --locked --offline --test sparse_vm -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($vm -join [Environment]::NewLine) -notlike ''*R264_VIRTUAL_RESERVE_SELECTIVE_COMMIT_PASS reserved=201326592 committed=8192*'') -or (($vm -join [Environment]::NewLine) -notlike ''*R264_PRECOMMIT_FAIL_CLOSED_PASS negatives=7*'') -or (($vm -join [Environment]::NewLine) -notlike ''*R264_MALFORMED_RESERVATION_REJECTED cases=5*'') -or (($vm -join [Environment]::NewLine) -notlike ''*R264_RELEASE_CYCLES_PASS cycles=32 guest_executed=0*'')) {'
        '            throw ''R264_SPARSE_VM_NATIVE_CI_FAILED'''
        '          }'
        '          Write-Output ''R264_SPARSE_VM_NATIVE_CI_PASS cases=4'''
        '      - name: R266 sparse PE raw-byte Win32 read-only differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $rawPages = @(& cargo.exe test --locked --offline --test sparse_raw_pages -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($rawPages -join [Environment]::NewLine) -notlike ''*R266_RAW_PAGE_ORACLE_PASS reserved=201326592 committed=12288 pages=3 guest_executed=0*'') -or (($rawPages -join [Environment]::NewLine) -notlike ''*R266_FILE_METADATA_NEGATIVES_PASS cases=5*'') -or (($rawPages -join [Environment]::NewLine) -notlike ''*R266_PAGE_PRECOMMIT_NEGATIVES_PASS cases=7*'') -or (($rawPages -join [Environment]::NewLine) -notlike ''*R266_PAGE_COPY_RELEASE_PASS cycles=64 guest_executed=0*'')) {'
        '            throw ''R266_NATIVE_RAW_PAGE_CI_FAILED'''
        '          }'
        '          Write-Output ''R266_NATIVE_RAW_PAGE_CI_PASS cases=4'''
        '      - name: R268 exact PE Win64 six-argument indirect IAT differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $sixArgs = @(& cargo.exe test --locked --offline --test six_arg_import -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or ($sixArgs -cnotcontains ''test r268_six_win64_arguments_survive_indirect_iat_call ... R268_SIX_ARG_IAT_NATIVE_PASS cases=10'') -or ($sixArgs -cnotcontains ''test r268_nonallowlisted_machine_and_import_mutations_are_rejected ... R268_SIX_ARG_MUTANTS_REJECTED cases=12'') -or ($sixArgs -cnotcontains ''test r268_repeat_native_wx_iat_and_unwind_lifetimes ... R268_SIX_ARG_LIFETIME_PASS iterations=32'')) {'
        '            throw ''R268_SIX_ARG_NATIVE_CI_FAILED'''
        '          }'
        '          $sixArgs | ForEach-Object { Write-Output $_ }'
        '          Write-Output ''R268_SIX_ARG_CI_PASS cases=3'''
        '      - name: R269 fixed PE owned Win64 thread IAT differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $ownedThread = @(& cargo.exe test --locked --offline --test owned_thread_import -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($ownedThread -join [Environment]::NewLine) -notlike ''*R269_GUEST_IAT_OWNED_THREAD_PASS cases=4*'') -or (($ownedThread -join [Environment]::NewLine) -notlike ''*R269_GUEST_IAT_NEGATIVES_PASS cases=15*'') -or (($ownedThread -join [Environment]::NewLine) -notlike ''*R269_GUEST_IAT_THREAD_LIFETIME_PASS iterations=32*'')) {'
        '            throw ''R269_OWNED_THREAD_IAT_CI_FAILED'''
        '          }'
        '          $ownedThread | ForEach-Object { Write-Output $_ }'
        '          Write-Output ''R269_OWNED_THREAD_IAT_NATIVE_CI_PASS cases=3'''
        '      - name: R269 native GPU failure witness differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $fault = @(& cargo.exe test --locked --offline --test r256_gpu_fence_trace r269_native_gpu_failure_cannot_hide_behind_complete_success_receipt -- --exact --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($fault -join [Environment]::NewLine) -notlike ''*R269_GPU_FAULT_WITNESS_NEGATIVES_PASS cases=10*'')) {'
        '            throw ''R269_NATIVE_GPU_FAULT_CI_FAILED'''
        '          }'
        '          $fault | ForEach-Object { Write-Output $_ }'
        '          Write-Output ''R269_NATIVE_GPU_FAULT_CI_PASS'''
        '      - name: R258 bounded WER fail-fast signature differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $wer = @(& pwsh -NoProfile -NonInteractive -File ./tests/r258-wer-crash.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '          if ($LASTEXITCODE -ne 0 -or (($wer -join "`n") -notlike ''*R258_NATIVE_WER_CONTRACT_PASS cases=9*'')) {'
        '            throw ''R258_WER_CI_DIFFERENTIAL_FAILED'''
        '          }'
        '      - name: R260 bounded x64 minidump and CLI differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $dump = @(& cargo.exe test --locked --offline --test minidump_fault -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or'
        '              (($dump -join "`n") -notlike ''*R260_MINIDUMP_SYNTHETIC_PASS cases=9 negatives=8*'') -or'
        '              (($dump -join "`n") -notlike ''*R260_MINIDUMP_CLI_ROUNDTRIP_PASS*'') -or'
        '              (($dump -join "`n") -notlike ''*R260_MINIDUMP_CLI_BAD_MAGIC_REJECTED_PASS*'')) {'
        '            throw ''R260_MINIDUMP_CI_DIFFERENTIAL_FAILED'''
        '          }'
    ) -join [Environment]::NewLine
    Assert-NativeCi $nativeFixture
    # R271: an omitted manual trigger must fail before native gate acceptance.
    $withoutDispatch = $nativeFixture.Replace('  workflow_dispatch:', '')
    $caught = $false
    try { Assert-NativeCi $withoutDispatch } catch {
        $caught = $_.Exception.Message -ceq 'R271_EXACT_MAIN_DISPATCH_REQUIRED'
    }
    if (-not $caught) { throw 'R271_MANUAL_DISPATCH_FAIL_OPEN' }
    Write-Output 'R271_MANUAL_DISPATCH_NEGATIVE_PASS cases=1'
    # R275: manual workflow success is not a PR merge-context status.
    # Both default-branch push and pull_request triggers are mandatory.
    $separator = [Environment]::NewLine
    $requiredEvents = @(
        ('  push:' + $separator + '    branches: [main]')
        ('  pull_request:' + $separator + '    branches: [main]')
    )
    foreach ($event in $requiredEvents) {
        if (-not $nativeFixture.Contains($event)) { throw 'R275_CI_EVENT_FIXTURE_DRIFT' }
        foreach ($mutation in @('', $event.Replace('[main]', '[dev]'))) {
            $mutant = $nativeFixture.Replace($event, $mutation)
            if ($mutant -ceq $nativeFixture) { throw 'R275_EVENT_MUTANT_NOT_APPLIED' }
            $caught = $false
            try { Assert-NativeCi $mutant } catch {
                $caught = $_.Exception.Message -ceq 'R275_DEFAULT_BRANCH_EVENT_REQUIRED'
            }
            if (-not $caught) { throw 'R275_EVENT_TRIGGER_FAIL_OPEN' }
        }
    }
    Write-Output 'R275_DEFAULT_BRANCH_EVENT_NEGATIVES_PASS cases=4'
    # R277: duplicated or missing root event map must never get a PASS.
    foreach ($mutant in @(
        $nativeFixture.Replace('on:', ''),
        ($nativeFixture + [Environment]::NewLine + 'on:' + [Environment]::NewLine + '  workflow_dispatch:')
    )) {
        if ($mutant -ceq $nativeFixture) { throw 'R277_ROOT_EVENT_MUTANT_NOT_APPLIED' }
        $caught = $false
        try { Assert-NativeCi $mutant } catch {
            $caught = $_.Exception.Message -ceq 'R277_ON_BLOCK_REQUIRED'
        }
        if (-not $caught) { throw 'R277_EVENT_ROOT_FAIL_OPEN' }
    }
    Write-Output 'R277_EVENT_ROOT_NEGATIVES_PASS cases=2'
    # R252 test-first: losing a mandatory R250 marker or its assertion must fail.
    $r252Mutations = @(
        '              ''R250_TWO_IMPORT_WIN64_ABI_PASS cases=6'','
        '              ''R250_CLI_PID_HOST_IAT_PASS positives=4 negatives=4'''
        '              throw (''R250_REQUIRED_MARKER_MISSING '' + $marker)'
    )
    foreach ($removed in $r252Mutations) {
        $mutant = $nativeFixture.Replace($removed, '')
        if ($removed -like '*R250_CLI_PID_HOST_IAT_PASS*') {
            # Removing the final array element must also remove the previous comma.
            $mutant = $mutant.Replace(
                "              'R250_NAMED_PID_HOST_ABI_PASS cases=6 negatives=8',",
                "              'R250_NAMED_PID_HOST_ABI_PASS cases=6 negatives=8'")
        }
        if ($mutant -ceq $nativeFixture) { throw 'R252_MUTANT_NOT_APPLIED' }
        $caught = $false
        try { Assert-NativeCi $mutant } catch {
            $caught = $_.Exception.Message -like 'R252_*'
        }
        if (-not $caught) { throw ('R252_R250_MARKER_FAIL_OPEN ' + $removed) }
    }
    $r252NoThrow = $nativeFixture.Replace(
        '              throw (''R250_REQUIRED_MARKER_MISSING '' + $marker)',
        '              Write-Output (''R250_REQUIRED_MARKER_MISSING '' + $marker)')
    $caught = $false
    try { Assert-NativeCi $r252NoThrow } catch {
        $caught = $_.Exception.Message -like 'R252_*'
    }
    if (-not $caught) { throw 'R252_NO_THROW_MARKER_CHECK_ACCEPTED' }
    Write-Output 'R252_R250_MARKER_NEGATIVES_PASS cases=4'
    foreach ($drop in @('    needs: publication-policy', '      - name: Native Rust regression tests', '      - name: Cross-format Git blob SHA-1 and SHA-256', '      - name: R228 bounded native import scan', '      - name: Native executable positive and negative', '      - name: R222 native Windows import TLS differential', '          $observed = @(& $script -RepoRoot $env:GITHUB_WORKSPACE)', '      - name: R230 native x64 machine code differential', '          $entryResults = @(& cargo.exe test --locked --offline --test native_entry -- --nocapture --test-threads=1)', '      - name: R233 fixed synthetic PE entry differential', '          $mappedResults = @(& cargo.exe test --locked --offline --test mapped_entry -- --nocapture --test-threads=1)', '      - name: R234 fixed Win64 synthetic IAT callback differential', '          $bridgeResults = @(& cargo.exe test --locked --offline --test import_bridge -- --nocapture --test-threads=1)', '      - name: R235 bounded host work budget differential', '          $budgetResults = @(& cargo.exe test --locked --offline --test work_budget -- --nocapture --test-threads=1)')) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $_.Exception.Message -like 'R211_NATIVE_CI_INCOMPLETE *' }
        if (-not $caught) { throw ('R216_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    # R287: a source-matched native CLI is not optional. Deleting each
    # required line from the actual workflow must fail closed.
    $r287Required = @(
        '      - name: R285 source-bound native metadata CLI admission'
        '          $coverage = @(& $exe coverage $exe)'
        '          $triage = @(& $exe triage $exe)'
        "          Write-Output 'R285_NATIVE_CLI_SOURCE_BOUNDARY_PASS positives=2 negatives=1'"
    )
    foreach ($requiredLine in $r287Required) {
        if (-not $nativeFixture.Contains($requiredLine)) { throw 'R287_CLI_FIXTURE_MISSING' }
        $mutant = $nativeFixture.Replace($requiredLine, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R287_NATIVE_CLI_GATE_FAIL_OPEN ' + $requiredLine) }
    }
    Write-Output 'R287_NATIVE_CLI_GATE_NEGATIVES_PASS cases=4'
    # R288: deleting the Windows mutation-test invocation or its fail gate
    # must not produce a green publication policy.
    $r288Required = @(
        '      - name: R288 fail-closed owner admission mutation negative'
        '          pwsh -NoProfile -NonInteractive -File ./tests/r288-owner-title-admission.ps1'
        '          if ($LASTEXITCODE -ne 0) { throw ''R288_OWNER_ADMISSION_MUTATION_FAILED'' }'
        "          Write-Output 'R288_OWNER_ADMISSION_MUTATION_CI_PASS'"
    )
    foreach ($requiredLine in $r288Required) {
        if (-not $nativeFixture.Contains($requiredLine)) { throw 'R288_CI_FIXTURE_MISSING' }
        $mutant = $nativeFixture.Replace($requiredLine, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $_.Exception.Message -like 'R211_NATIVE_CI_INCOMPLETE *' }
        if (-not $caught) { throw ('R288_CI_FAIL_OPEN ' + $requiredLine) }
    }
    Write-Output 'R288_OWNER_ADMISSION_CI_MUTANTS_PASS cases=4'
    # R235 - mutate the original full synthetic native job; expect rejection.
    $cargoCommands = @(
        '        run: cargo fmt --all -- --check'
        '        run: cargo clippy --workspace --all-targets --locked -- -D warnings'
        '        run: cargo test --workspace --locked -- --test-threads=1'
        '        run: cargo build --workspace --locked'
    )
    foreach ($command in $cargoCommands) {
        if (-not $nativeFixture.Contains($command)) { throw ('R235_NOOP_FIXTURE_MISSING ' + $command) }
        $mutant = $nativeFixture.Replace($command, "        run: Write-Output 'R235_NOOP'")
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R235_CARGO_NOOP_ACCEPTED ' + $command) }
    }
    Write-Output 'R235_CARGO_NOOP_MUTANTS_REJECTED cases=4'
    # R289: default-members must not silently exclude new workspace crates.
    foreach ($scoped in @(
        '        run: cargo clippy --workspace --all-targets --locked -- -D warnings'
        '        run: cargo test --workspace --locked -- --test-threads=1'
        '        run: cargo build --workspace --locked'
    )) {
        if (-not $nativeFixture.Contains($scoped)) { throw ('R289_SCOPE_FIXTURE_MISSING ' + $scoped) }
        $mutant = $nativeFixture.Replace($scoped, $scoped.Replace(' --workspace', ''))
        if ($mutant -ceq $nativeFixture) { throw 'R289_SCOPE_MUTATION_NOT_APPLIED' }
        $caught = $false
        try { Assert-NativeCi $mutant } catch {
            $caught = $_.Exception.Message -like 'R235_NATIVE_CARGO_COMMAND_MISMATCH*'
        }
        if (-not $caught) { throw 'R289_UNSCOPED_CARGO_ADMITTED' }
    }
    Write-Output 'R289_WORKSPACE_SCOPE_NEGATIVES_PASS cases=3'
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
    # R236 refuses a missing native DXGI step, missing exact invocation
    # and a command displaced into an unrelated CI step.
    $r236Command = '          $observedDxgi = @(& pwsh -NoProfile -NonInteractive -File ./tests/r236-dxgi-budget.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
    foreach ($drop in @('      - name: R236 native DXGI budget ABI selftest', $r236Command)) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R236_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    $misplaced = $nativeFixture.Replace($r236Command, '')
    $misplaced = $misplaced.Replace('      - name: Rust format', ($r236Command + "`n      - name: Rust format"))
    $caught = $false
    try { Assert-NativeCi $misplaced } catch { $caught = $true }
    if (-not $caught) { throw 'R236_MISPLACED_COMMAND_ACCEPTED' }
    Write-Output 'R236_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=3'
    # Fail closed on the R237 step or its command disappearing, being moved,
    # or being replaced by an advisory disabled command.
    $r237Command = '          $dynamicResults = @(& cargo.exe test --locked --offline --test dxgi_admission -- --nocapture --test-threads=1)'
    foreach ($drop in @('      - name: R237 changing DXGI budget admission differential', $r237Command)) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R237_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    $moved = $nativeFixture.Replace($r237Command, '')
    $moved = $moved.Replace('      - name: Rust format', ($r237Command + "`n      - name: Rust format"))
    $caught = $false
    try { Assert-NativeCi $moved } catch { $caught = $true }
    if (-not $caught) { throw 'R237_MISPLACED_NATIVE_GATE_ACCEPTED' }
    $disabled = $nativeFixture.Replace('      - name: R237 changing DXGI budget admission differential', "      - name: R237 changing DXGI budget admission differential`n        if: false")
    $caught = $false
    try { Assert-NativeCi $disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R237_SKIPPED_NATIVE_GATE_ACCEPTED' }
    Write-Output 'R237_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=4'
    # R240: original compiler + mutation controls must stay in a named,
    # enabled Windows native CI step with the exact executable invocation.
    $r240Step = '      - name: R240 native D3D12 copy fence selftest'
    $r240Cmd = '          $d3d12Results = @(& pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
    foreach ($drop in @($r240Step, $r240Cmd)) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R240_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    $moved = $nativeFixture.Replace($r240Cmd, '')
    $moved = $moved.Replace('      - name: Rust format', ($r240Cmd + [Environment]::NewLine + '      - name: Rust format'))
    $caught = $false
    try { Assert-NativeCi $moved } catch { $caught = $true }
    if (-not $caught) { throw 'R240_MISPLACED_NATIVE_GATE_ACCEPTED' }
    $skipped = $nativeFixture.Replace($r240Step, ($r240Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R240_SKIPPED_NATIVE_GATE_ACCEPTED' }
    Write-Output 'R240_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=4'
    $r259Step = '      - name: R259 native DXIL compute selftest'
    $r259Cmd = '          $computeResults = @(& pwsh -NoProfile -NonInteractive -File ./tests/r259-dxil-compute.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
    foreach ($drop in @($r259Step, $r259Cmd)) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R259_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    $disabled = $nativeFixture.Replace($r259Step, ($r259Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R259_SKIPPED_NATIVE_GATE_ACCEPTED' }
    Write-Output 'R259_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=3'
    # R271: each missing native witness, command, throw or disabled
    # workflow step must reject publication, not merely suppress a PASS.
    $r271Step = '      - name: R271 DXIL source-keyed precompile cache differential'
    $r271Missing = @(
        $r271Step
        '          $cacheResults = @(& pwsh -NoProfile -NonInteractive -File ./tests/r271-precompile-cache.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        'R271_DXIL_PRECOMPILE_HIT_MISS_PASS cases=2'
        'R271_DXIL_PRECOMPILE_NO_REWRITE_PASS'
        'R271_DXIL_PRECOMPILE_INVALIDATION_PASS cases=3'
        'R271_DXIL_PRECOMPILE_NEGATIVES_PASS cases=4'
        'R272_SOURCE_PREPROCESSOR_NEGATIVES_PASS cases=2'
        'R279_DXIL_FORGED_DIGEST_MAGIC_NEGATIVE_PASS cases=1'
        'R280_DXBC_CONTAINER_SIZE_NEGATIVE_PASS cases=1'
        'R284_DXBC_PART_BOUNDS_NEGATIVES_PASS cases=2'
        'R285_DXBC_PART_SPAN_NEGATIVES_PASS cases=2'
        'R271_OWNED_TEST_SCRATCH_CLEANED'
        '            throw ''R271_PRECOMPILE_NATIVE_CI_FAILED'''
        '          Write-Output ''R271_PRECOMPILE_NATIVE_CI_PASS'''
    )
    foreach ($missing in $r271Missing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R271_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R271_NATIVE_CI_FAIL_OPEN ' + $missing) }
    }
    $disabled271 = $nativeFixture.Replace($r271Step, ($r271Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabled271 } catch { $caught = $true }
    if (-not $caught) { throw 'R271_NATIVE_CI_DISABLED_ACCEPTED' }
    Write-Output 'R271_NATIVE_CI_NEGATIVES_PASS cases=14'
    # R250 RED: removing, relocating or disabling the SDK/Rust oracle
    # must make publication policy reject the workflow.
    $r250Step = '      - name: R250 native Win64 virtual unwind and SDK layout oracle'
    $r250Layout = '          $layout = @(& pwsh -NoProfile -NonInteractive -File ./tests/r250-win64-context-layout.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
    $r250Rust = '          $native = @(& cargo.exe test --locked --offline --test import_bridge r250_cli_reconstructs_native_prolog_body_and_epilog -- --nocapture --test-threads=1)'
    foreach ($drop in @($r250Step, $r250Layout, $r250Rust)) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R250_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    $moved = $nativeFixture.Replace($r250Layout, '')
    $moved = $moved.Replace('      - name: Rust format', ($r250Layout + [Environment]::NewLine + '      - name: Rust format'))
    $caught = $false
    try { Assert-NativeCi $moved } catch { $caught = $true }
    if (-not $caught) { throw 'R250_MISPLACED_NATIVE_GATE_ACCEPTED' }
    $skipped = $nativeFixture.Replace($r250Step, ($r250Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R250_SKIPPED_NATIVE_GATE_ACCEPTED' }
    $r250Marker = "          Write-Output 'R250_NATIVE_UNWIND_CI_PASS'"
    $withoutMarker = $nativeFixture.Replace($r250Marker, '')
    if ($withoutMarker -ceq $nativeFixture) { throw 'R250_MARKER_FIXTURE_MISSING' }
    $caught = $false
    try { Assert-NativeCi $withoutMarker } catch { $caught = $true }
    if (-not $caught) { throw 'R250_NATIVE_WITNESS_REMOVAL_ACCEPTED' }
    Write-Output 'R250_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=6'
    $r253Step = '      - name: R253 first-hop redacted import coverage differential'
    $r253Cmd = '          $firstHop = @(& cargo.exe test --locked --offline --test import_symbols r253_first_hop_coverage_is_redacted_and_never_admits_guest_execution -- --exact --nocapture --test-threads=1)'
    $r253Throw = '            throw ''R253_NATIVE_FIRST_HOP_ORACLE_FAILED'''
    foreach ($drop in @($r253Step, $r253Cmd, $r253Throw)) {
        if (-not $nativeFixture.Contains($drop)) { throw 'R253_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R253_MANDATORY_CI_CONTRACT_BYPASSED ' + $drop) }
    }
    $skipped = $nativeFixture.Replace($r253Step, ($r253Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R253_SKIPPED_CI_STEP_ACCEPTED' }
    Write-Output 'R253_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=4'
    # R255 first-uncovered coordinate evidence must be a distinct enabled CI gate.
    $r255CoordinateStep = '      - name: R255 first-uncovered import-coordinate differential'
    $r255CoordinateCmd = '          $uncovered = @(& cargo.exe test --locked --offline --test import_symbols r255_first_non_candidate_location_is_redacted_and_never_admits_guest_code -- --exact --nocapture --test-threads=1)'
    $r255CoordinateThrow = '            throw ''R255_NATIVE_FIRST_DIFFERENCE_FAILED'''
    foreach ($drop in @($r255CoordinateStep, $r255CoordinateCmd, $r255CoordinateThrow)) {
        if (-not $nativeFixture.Contains($drop)) { throw 'R255_COORDINATE_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R255_COORDINATE_CI_BYPASS ' + $drop) }
    }
    $skip = $nativeFixture.Replace($r255CoordinateStep, ($r255CoordinateStep + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $skip } catch { $caught = $true }
    if (-not $caught) { throw 'R255_COORDINATE_DISABLED_CI_ACCEPTED' }
    $noMarker = $nativeFixture.Replace("          Write-Output 'R255_FIRST_UNCOVERED_NATIVE_CI_PASS'", '')
    $caught = $false
    try { Assert-NativeCi $noMarker } catch { $caught = $true }
    if (-not $caught) { throw 'R255_COORDINATE_MISSING_MARKER_ACCEPTED' }
    Write-Output 'R255_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=5'
    # R255 test-first fail-open: the real contract test command and five
    # negative/positive witnesses must be required in native Windows CI.
    $r255Step = '      - name: R255 source-bound import contract audit differential'
    $r255Cmd = '          $audit = @(& cargo.exe test --locked --offline --test import_contracts -- --nocapture --test-threads=1)'
    $r255Marker = '              ''R253_CONTRACT_FIRST_GAP_CLI_PASS'','
    $r255Throw = '              throw (''R255_IMPORT_CONTRACT_WITNESS_MISSING '' + $marker)'
    foreach ($removed in @($r255Step, $r255Cmd, $r255Marker, $r255Throw)) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R255_MUTANT_NOT_APPLIED' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R255_CONTRACT_CI_FAIL_OPEN ' + $removed) }
    }
    $r255Skipped = $nativeFixture.Replace(
        $r255Step, ($r255Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $r255Skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R255_DISABLED_CONTRACT_STEP_ACCEPTED' }
    Write-Output 'R255_CONTRACT_CI_NEGATIVES_PASS cases=5'
    # R256 GREEN: removal of any one typed API-set witness, or its
    # native success marker, must be rejected by the real AST gate.
    $r256Witnesses = @(
        "              'R256_APISET_BOOST_FIRST_IMPORT_PASS',"
        "              'R256_APISET_CASE_VERSION_DIFFERENTIAL_PASS',"
        "              'R256_ALL_KNOWN_APISET_STILL_NO_BOOT_PASS',"
        "              'R256_APISET_ORDINAL_NO_INFERRED_NAME_PASS',"
        "              'R256_APISET_LATE_INVALID_NO_PARTIAL_REPORT_PASS'"
        "          Write-Output 'R256_APISET_TYPED_CONTRACT_CI_PASS cases=5'"
    )
    foreach ($removed in $r256Witnesses) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R256_MUTANT_NOT_APPLIED' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R256_APISET_CI_FAIL_OPEN ' + $removed) }
    }
    Write-Output 'R256_APISET_CI_NEGATIVES_PASS cases=6'
    # R257: source-bound real Win64 contract markers must survive in their native step.
    $r257Witnesses = @(
        "              'R257_APISET_PID_TID_SHARED_FIRST_HOP_PASS',"
        "              'R257_APISET_PID_TID_NEGATIVES_PASS'"
        "          Write-Output 'R257_APISET_PID_TID_CI_PASS cases=2'"
    )
    foreach ($removed in $r257Witnesses) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R257_CI_FIXTURE_NOT_APPLIED' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R257_APISET_CI_FAIL_OPEN ' + $removed) }
    }
    Write-Output 'R257_APISET_CI_NEGATIVES_PASS cases=3'
    # R257 RED controls: command loss, marker loss, throw loss and disabled step.
    $r257Step = '      - name: R257 read-only external runtime observer selftest'
    $r257Cmd = '          $probe = @(& pwsh -NoProfile -NonInteractive -File ./tests/r257-victory-live.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
    $r257Marker = 'R257_NATIVE_OBSERVER_CONTRACT_PASS cases=5'
    $r257Throw = '            throw ''R257_OBSERVER_CI_SELFTEST_FAILED'''
    foreach ($drop in @($r257Step, $r257Cmd, $r257Marker, $r257Throw)) {
        if (-not $nativeFixture.Contains($drop)) { throw 'R257_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R257_NATIVE_CI_FAIL_OPEN ' + $drop) }
    }
    $skipped = $nativeFixture.Replace($r257Step,
        ($r257Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R257_DISABLED_NATIVE_OBSERVER_STEP_ACCEPTED' }
    Write-Output 'R257_NATIVE_CI_NEGATIVES_PASS cases=5'
    # R258 GREEN: removing or disabling the native WER witness must
    # fail the same parser/AST gate used on the checked-in workflow.
    $r258Step = '      - name: R258 bounded WER fail-fast signature differential'
    $r258Command = '          $wer = @(& pwsh -NoProfile -NonInteractive -File ./tests/r258-wer-crash.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
    $r258Marker = 'R258_NATIVE_WER_CONTRACT_PASS cases=9'
    $r258Throw = '            throw ''R258_WER_CI_DIFFERENTIAL_FAILED'''
    foreach ($removed in @($r258Step, $r258Command, $r258Marker, $r258Throw)) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R258_NATIVE_WER_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R258_WER_NATIVE_CI_FAIL_OPEN ' + $removed) }
    }
    $r258Skipped = $nativeFixture.Replace($r258Step,
        ($r258Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $r258Skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R258_WER_DISABLED_CI_ACCEPTED' }
    Write-Output 'R258_WER_NATIVE_CI_NEGATIVES_PASS cases=5'
    # R259: removing either native Win64 call witness, the required throw
    # or the step-local successful assertion must be caught by the AST gate.
    $r259Mutants = @(
        "              'R259_APISET_NATIVE_TWO_IMPORT_PASS',"
        "              'R259_APISET_NEGATIVE_PASS mutants=7 oversized=1',"
        "              'R259_APISET_LIFETIMES_PASS serial=256 parallel=256'"
        '              throw (''R259_REQUIRED_MARKER_MISSING '' + $marker)'
        "          Write-Output 'R259_APISET_NATIVE_CI_PASS cases=3'"
    )
    foreach ($removed in $r259Mutants) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R259_MUTANT_NOT_APPLIED' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R259_NATIVE_CI_FAIL_OPEN ' + $removed) }
    }
    Write-Output 'R259_NATIVE_CI_NEGATIVES_PASS cases=5'

    # R261: mutation controls must reject name, command, throw, witnesses and skip.
    $r261Step = '      - name: R261 bounded live DXGI telemetry differential'
    $r261Command = '          $live = @(& cargo.exe test --locked --offline --test r256_gpu_fence_trace r261_ -- --nocapture --test-threads=1)'
    $r261Throw = '            throw ''R261_GPU_LIVE_CI_FAILED'''
    $r261Guard = 'R261_LIVE_DXGI_FIELDS_REJECTED cases=4'
    $r261OverBudget = 'R261_LIVE_OVERBUDGET_ALLOWED cases=1'
    foreach ($removed in @($r261Step, $r261Command, $r261Throw, $r261Guard, $r261OverBudget)) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R261_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R261_NATIVE_CI_FAIL_OPEN ' + $removed) }
    }
    $disabled = $nativeFixture.Replace($r261Step,
        ($r261Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R261_NATIVE_DISABLED_STEP_ACCEPTED' }
    Write-Output 'R261_NATIVE_CI_NEGATIVES_PASS cases=6'
    # R264: required command, markers, throw and enabled status must fail closed.
    $r264Step = '      - name: R264 public API-set loader first-gap differential'
    $r264Cmd = '          $apiSetProbe = @(& cargo.exe test --locked --offline --test import_contracts r264_ -- --nocapture --test-threads=1)'
    $r264Throw = '            throw ''R264_APISET_NATIVE_CI_FAILED'''
    $r264Single = 'R264_SINGLE_SCAN_FIRST_GAP_PASS'
    $r264Version2 = 'R264_APISET_LOADER_NAME_ONLY_PASS'
    $r264Version0 = 'R264_V110_PUBLIC_APISET_LOADER_PASS'
    $r264Negative = 'R264_APISET_CASE_MODULE_ORDINAL_NEGATIVES_PASS cases=4'
    $r264Malformed = 'R264_CORRUPT_IAT_NO_PARTIAL_OBSERVATION_PASS'
    $r264Success = "          Write-Output 'R264_APISET_NATIVE_CI_PASS'"
    foreach ($removed in @($r264Step, $r264Cmd, $r264Throw, $r264Single,
        $r264Version2, $r264Version0, $r264Negative, $r264Malformed, $r264Success)) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R264_NATIVE_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R264_NATIVE_CI_FAIL_OPEN ' + $removed) }
    }
    $r264Disabled = $nativeFixture.Replace($r264Step,
        ($r264Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $r264Disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R264_NATIVE_CI_DISABLED_STEP_ACCEPTED' }
    Write-Output 'R264_NATIVE_CI_NEGATIVES_PASS cases=10'
    # R263: fail-closed mutants of the real named Windows source gate.
    $r263Step = '      - name: R263 bounded first-gap host export name differential'
    $r263Cmd = '          $hostProbe = @(& cargo.exe test --locked --offline --test import_contracts r26 -- --nocapture --test-threads=1)'
    $r263Throw = '            throw ''R263_HOST_NAME_CI_FAILED'''
    $r263Positive = 'R263_PUBLIC_HOST_NAME_ONLY_PASS'
    $r263Negatives = 'R263_WRONG_CASE_MODULE_ORDINAL_REJECTED cases=3'
    $r263Malformed = 'R263_LATE_CORRUPT_IAT_NO_RECEIPT_PASS'
    $r263Success = "          Write-Output 'R263_FIRST_GAP_HOST_NAME_CI_PASS'"
    foreach ($removed in @($r263Step, $r263Cmd, $r263Throw, $r263Positive,
        $r263Negatives, $r263Malformed, $r263Success)) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R263_NATIVE_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R263_NATIVE_CI_FAIL_OPEN ' + $removed) }
    }
    $r263Disabled = $nativeFixture.Replace($r263Step,
        ($r263Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $r263Disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R263_NATIVE_CI_DISABLED_ACCEPTED' }
    Write-Output 'R263_NATIVE_CI_NEGATIVES_PASS cases=8'
    # R264: the same required R263/R264 step must verify the one-pass
    # count and late-invalid IAT negative; omission is not a green test.
    foreach ($witness in @('R264_SINGLE_VALIDATED_IMPORT_PASS',
        'R264_LATE_INVALID_IAT_NO_ADVISORY_PASS')) {
        if (-not $nativeFixture.Contains($witness)) { throw 'R264_NATIVE_FIXTURE_DRIFT' }
        $missing = $nativeFixture.Replace($witness, '')
        $caught = $false
        try { Assert-NativeCi $missing } catch { $caught = $true }
        if (-not $caught) { throw ('R264_NATIVE_CI_FAIL_OPEN ' + $witness) }
    }
    Write-Output 'R264_NATIVE_CI_NEGATIVES_PASS cases=2'
    # R260: fail closed if the native test, exception witness, CLI witness,
    # rejection witness or throw disappears, or the whole step is disabled.
    $r260Step = '      - name: R260 bounded x64 minidump and CLI differential'
    $r260Cmd = '          $dump = @(& cargo.exe test --locked --offline --test minidump_fault -- --nocapture --test-threads=1)'
    $r260Mark = 'R260_MINIDUMP_SYNTHETIC_PASS cases=9 negatives=8'
    $r260Cli = 'R260_MINIDUMP_CLI_ROUNDTRIP_PASS'
    $r260Reject = 'R260_MINIDUMP_CLI_BAD_MAGIC_REJECTED_PASS'
    $r260Throw = '            throw ''R260_MINIDUMP_CI_DIFFERENTIAL_FAILED'''
    foreach ($removed in @($r260Step, $r260Cmd, $r260Mark, $r260Cli, $r260Reject, $r260Throw)) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R260_MINIDUMP_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R260_MINIDUMP_CI_FAIL_OPEN ' + $removed) }
    }
    $r260Skipped = $nativeFixture.Replace($r260Step,
        ($r260Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $r260Skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R260_MINIDUMP_DISABLED_CI_ACCEPTED' }
    Write-Output 'R260_MINIDUMP_NATIVE_CI_NEGATIVES_PASS cases=7'
    # R262 native test step cannot be omitted, disabled, or reduced to an
    # advisory "PASS" without executing both the positive and negative paths.
    $r262Step = '      - name: R262 sparse PE image header-only native differential'
    $r262Missing = @(
        $r262Step
        '          $sparse = @(& cargo.exe test --locked --offline --test sparse_layout -- --nocapture --test-threads=1)'
        '            throw ''R262_SPARSE_NATIVE_CI_FAILED'''
        'R262_LARGE_LAYOUT_CLI_PASS'
        'R262_SPARSE_NEGATIVES_PASS cases=7'
        'R262_HEADER_ONLY_PLAN_PASS file_virtual=1073741824 header_read_limit=2048'
        'R262_REORDERED_NONOVERLAP_PASS'
        '          Write-Output ''R262_SPARSE_NATIVE_CI_PASS cases=4'''
    )
    foreach ($missing in $r262Missing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R262_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R262_SPARSE_CI_FAIL_OPEN ' + $missing) }
    }
    $disabled = $nativeFixture.Replace(
        $r262Step,
        ($r262Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R262_SPARSE_DISABLED_STEP_ACCEPTED' }
    Write-Output 'R262_SPARSE_NATIVE_CI_NEGATIVES_PASS cases=9'
    # R264: require one real, enabled native VM test and four exact witnesses.
    $r264Step = '      - name: R264 Windows sparse virtual memory ownership differential'
    $r264Missing = @(
        $r264Step
        '          $vm = @(& cargo.exe test --locked --offline --test sparse_vm -- --nocapture --test-threads=1)'
        '            throw ''R264_SPARSE_VM_NATIVE_CI_FAILED'''
        'R264_VIRTUAL_RESERVE_SELECTIVE_COMMIT_PASS reserved=201326592 committed=8192'
        'R264_PRECOMMIT_FAIL_CLOSED_PASS negatives=7'
        'R264_MALFORMED_RESERVATION_REJECTED cases=5'
        'R264_RELEASE_CYCLES_PASS cycles=32 guest_executed=0'
        '          Write-Output ''R264_SPARSE_VM_NATIVE_CI_PASS cases=4'''
    )
    foreach ($missing in $r264Missing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R264_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R264_NATIVE_CI_FAIL_OPEN ' + $missing) }
    }
    $disabled = $nativeFixture.Replace(
        $r264Step,
        ($r264Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R264_NATIVE_CI_DISABLED_ACCEPTED' }
    Write-Output 'R264_NATIVE_CI_NEGATIVES_PASS cases=9'
    # R266: intentionally corrupt each required native witness or CI control.
    $r266Step = '      - name: R266 sparse PE raw-byte Win32 read-only differential'
    $r266Missing = @(
        $r266Step
        '          $rawPages = @(& cargo.exe test --locked --offline --test sparse_raw_pages -- --nocapture --test-threads=1)'
        '            throw ''R266_NATIVE_RAW_PAGE_CI_FAILED'''
        'R266_RAW_PAGE_ORACLE_PASS reserved=201326592 committed=12288 pages=3 guest_executed=0'
        'R266_FILE_METADATA_NEGATIVES_PASS cases=5'
        'R266_PAGE_PRECOMMIT_NEGATIVES_PASS cases=7'
        'R266_PAGE_COPY_RELEASE_PASS cycles=64 guest_executed=0'
        '          Write-Output ''R266_NATIVE_RAW_PAGE_CI_PASS cases=4'''
    )
    foreach ($missing in $r266Missing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R266_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R266_NATIVE_CI_FAIL_OPEN ' + $missing) }
    }
    $disabledR266 = $nativeFixture.Replace(
        $r266Step,
        ($r266Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabledR266 } catch { $caught = $true }
    if (-not $caught) { throw 'R266_NATIVE_CI_DISABLED_ACCEPTED' }
    Write-Output 'R266_NATIVE_CI_NEGATIVES_PASS cases=9'
    # R268: mutation check includes direct native command, three independent
    # evidence markers, guard throw, success receipt and disabled-step bypass.
    $r268Step = '      - name: R268 exact PE Win64 six-argument indirect IAT differential'
    $r268Missing = @(
        $r268Step
        '          $sixArgs = @(& cargo.exe test --locked --offline --test six_arg_import -- --nocapture --test-threads=1)'
        'R268_SIX_ARG_IAT_NATIVE_PASS cases=10'
        'R268_SIX_ARG_MUTANTS_REJECTED cases=12'
        'R268_SIX_ARG_LIFETIME_PASS iterations=32'
        '            throw ''R268_SIX_ARG_NATIVE_CI_FAILED'''
        '          Write-Output ''R268_SIX_ARG_CI_PASS cases=3'''
    )
    foreach ($missing in $r268Missing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R268_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R268_NATIVE_CI_FAIL_OPEN ' + $missing) }
    }
    $disabledR268 = $nativeFixture.Replace(
        $r268Step,
        ($r268Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabledR268 } catch { $caught = $true }
    if (-not $caught) { throw 'R268_NATIVE_CI_DISABLED_ACCEPTED' }
    Write-Output 'R268_NATIVE_CI_NEGATIVES_PASS cases=8'
    # R269: a green test must not pass from a broader wildcard or
    # from a different count sharing the original numeric prefix.
    $exactR268Witness = '($sixArgs -cnotcontains ''test r268_six_win64_arguments_survive_indirect_iat_call ... R268_SIX_ARG_IAT_NATIVE_PASS cases=10'')'
    if (-not $nativeFixture.Contains($exactR268Witness)) { throw 'R269_EXACT_FIXTURE_DRIFT' }
    foreach ($weakened in @(
        '($sixArgs -cnotcontains ''test r268_six_win64_arguments_survive_indirect_iat_call ... R268_SIX_ARG_IAT_NATIVE_PASS cases=100'')',
        '(($sixArgs -join [Environment]::NewLine) -notlike ''*R268_SIX_ARG_IAT_NATIVE_PASS cases=10*'')'
    )) {
        $mutant = $nativeFixture.Replace($exactR268Witness, $weakened)
        $caught = $false
        try { Assert-NativeCi $mutant } catch {
            $caught = $_.Exception.Message -like 'R269_NATIVE_CI_EXACT_WITNESS_MISSING *'
        }
        if (-not $caught) { throw 'R269_EXACT_WITNESS_FAIL_OPEN' }
    }
    Write-Output 'R269_EXACT_WITNESS_NEGATIVES_PASS cases=2'
    # R269: exact command, three outcome markers, exit guard and disabled
    # step are all tested as independent contract-breaking mutations.
    $r269Step = '      - name: R269 fixed PE owned Win64 thread IAT differential'
    $r269Missing = @(
        $r269Step
        '          $ownedThread = @(& cargo.exe test --locked --offline --test owned_thread_import -- --nocapture --test-threads=1)'
        'R269_GUEST_IAT_OWNED_THREAD_PASS cases=4'
        'R269_GUEST_IAT_NEGATIVES_PASS cases=15'
        'R269_GUEST_IAT_THREAD_LIFETIME_PASS iterations=32'
        '            throw ''R269_OWNED_THREAD_IAT_CI_FAILED'''
        '          Write-Output ''R269_OWNED_THREAD_IAT_NATIVE_CI_PASS cases=3'''
    )
    foreach ($missing in $r269Missing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R269_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R269_NATIVE_CI_FAIL_OPEN ' + $missing) }
    }
    $disabledR269 = $nativeFixture.Replace(
        $r269Step,
        ($r269Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabledR269 } catch { $caught = $true }
    if (-not $caught) { throw 'R269_NATIVE_CI_DISABLED_ACCEPTED' }
    Write-Output 'R269_NATIVE_CI_NEGATIVES_PASS cases=8'
    # R269: native fault marker cannot become a PASS through a disabled step,
    # missing command, absent witness or removed top-level throw.
    $r269GpuStep = '      - name: R269 native GPU failure witness differential'
    $r269GpuMissing = @(
        $r269GpuStep
        '          $fault = @(& cargo.exe test --locked --offline --test r256_gpu_fence_trace r269_native_gpu_failure_cannot_hide_behind_complete_success_receipt -- --exact --nocapture --test-threads=1)'
        'R269_GPU_FAULT_WITNESS_NEGATIVES_PASS cases=10'
        '            throw ''R269_NATIVE_GPU_FAULT_CI_FAILED'''
        '          Write-Output ''R269_NATIVE_GPU_FAULT_CI_PASS'''
    )
    foreach ($missing in $r269GpuMissing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R269_GPU_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R269_NATIVE_GPU_FAULT_CI_FAIL_OPEN ' + $missing) }
    }
    $r269GpuDisabled = $nativeFixture.Replace(
        $r269GpuStep,
        ($r269GpuStep + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $r269GpuDisabled } catch { $caught = $true }
    if (-not $caught) { throw 'R269_NATIVE_GPU_FAULT_CI_DISABLED_ACCEPTED' }
    Write-Output 'R269_NATIVE_GPU_FAULT_CI_NEGATIVES_PASS cases=6'
    # R242 test-first: static native CI gates must reject PowerShell early success
    # even when the required command remains as source text in its named step.
    $r242Transfers = @(
        @{ Name = 'before-exit'; Statement = '          exit 0'; After = $false }
        @{ Name = 'nested-if'; Statement = '          if ($true) { exit 0 }'; After = $false }
        @{ Name = 'semicolon-exit'; Statement = '          $null = 1; exit 0'; After = $false }
        @{ Name = 'before-return'; Statement = '          return'; After = $false }
        @{ Name = 'nested-return'; Statement = '          if ($true) { return }'; After = $false }
        @{ Name = 'after-command'; Statement = '          exit 0'; After = $true }
        @{ Name = 'masked-if'; Statement = '          if ($LASTEXITCODE -ne 0) { exit 0 }'; After = $true }
    )
    $r242Rejected = 0
    foreach ($case in $r242Transfers) {
        $replacement = if ($case.After) { $r236Command + [Environment]::NewLine + $case.Statement } else { $case.Statement + [Environment]::NewLine + $r236Command }
        $mutant = $nativeFixture.Replace($r236Command, $replacement)
        if ($mutant -ceq $nativeFixture) { throw 'R242_NATIVE_FIXTURE_NOT_MUTATED' }
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $_.Exception.Message -like 'R242_NATIVE_SCRIPT_EARLY_SUCCESS *' }
        if (-not $caught) { throw ('R242_NATIVE_CONTROL_TRANSFER_ACCEPTED case=' + $case.Name) }
        $r242Rejected++
    }
    # Source strings containing exit/return are not PowerShell control transfers.
    $r242Safe = $nativeFixture.Replace($r236Command, ('          Write-Output ''literal exit 0 and return''' + [Environment]::NewLine + $r236Command))
    Assert-NativeCi $r242Safe
    Write-Output ('R242_NATIVE_AST_CONTROL_TRANSFER_REJECTED cases=' + $r242Rejected + ' literal_control=1')
    # R244 RED: a required command must be a top-level executable assignment.
    # Raw text and a parsed script without exit/return do not establish reachability.
    $r244Mutants = @(
        @{ Name = 'false-branch'; Code = ('          if ($false) {' + [Environment]::NewLine + $r236Command + [Environment]::NewLine + '          }') }
        @{ Name = 'inert-here-string'; Code = ("          `$unused = @'" + [Environment]::NewLine + $r236Command + [Environment]::NewLine + "          '@") }
        @{ Name = 'unused-function'; Code = ('          function NeverCalled {' + [Environment]::NewLine + $r236Command + [Environment]::NewLine + '          }') }
    )
    $r244Rejected = 0
    foreach ($case in $r244Mutants) {
        $mutant = $nativeFixture.Replace($r236Command, $case.Code)
        if ($mutant -ceq $nativeFixture) { throw 'R244_MUTANT_NOT_APPLIED' }
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $_.Exception.Message -like 'R244_NATIVE_REQUIRED_COMMAND_NOT_TOPLEVEL *' }
        if (-not $caught) { throw ('R244_NATIVE_UNREACHABLE_COMMAND_ACCEPTED case=' + $case.Name) }
        $r244Rejected++
    }
    # Control: the original fixture must retain a real top-level invocation.
    Assert-NativeCi $nativeFixture
    Write-Output ('R244_NATIVE_TOPLEVEL_COMMAND_REJECTED cases=' + $r244Rejected + ' positive=1')
    # Both controls must be rejected by Assert-NativeCi, not merely mentioned.
    $r244Marker = "              'R244_FAIL_CLOSED_DIFFERENTIAL_PASS negatives=4 positive=1',"
    $without = $nativeFixture.Replace($r244Marker, '')
    if ($without -ceq $nativeFixture) { throw 'R244_FIXTURE_MARKER_MISSING' }
    $caught = $false
    try { Assert-NativeCi $without } catch { $caught = $true }
    if (-not $caught) { throw 'R244_REMOVED_MARKER_ACCEPTED' }
    $moved = $without.Replace('      - name: Rust format',
                              ($r244Marker + [Environment]::NewLine + '      - name: Rust format'))
    $caught = $false
    try { Assert-NativeCi $moved } catch { $caught = $true }
    if (-not $caught) { throw 'R244_CROSS_STEP_MARKER_ACCEPTED' }
    Write-Output 'R244_NATIVE_CI_MARKER_NEGATIVES_PASS cases=2'
    # R246 test-first: the required native command must not be skipped by an
    # implicit loop control transfer which can exit pwsh successfully.
    $r246Cases = @(
        @{ Name = 'before-break'; Statement = '          break'; After = $false }
        @{ Name = 'before-continue'; Statement = '          continue'; After = $false }
        @{ Name = 'nested-break'; Statement = '          if ($true) { break }'; After = $false }
        @{ Name = 'nested-continue'; Statement = '          if ($true) { continue }'; After = $false }
        @{ Name = 'after-break'; Statement = '          break'; After = $true }
        @{ Name = 'after-continue'; Statement = '          continue'; After = $true }
    )
    $r246Rejected = 0
    foreach ($case in $r246Cases) {
        $replacement = if ($case.After) {
            $r236Command + [Environment]::NewLine + $case.Statement
        } else {
            $case.Statement + [Environment]::NewLine + $r236Command
        }
        $mutant = $nativeFixture.Replace($r236Command, $replacement)
        if ($mutant -ceq $nativeFixture) { throw 'R246_NATIVE_FIXTURE_NOT_MUTATED' }
        $caught = $false
        try { Assert-NativeCi $mutant } catch {
            $caught = $_.Exception.Message -like 'R246_NATIVE_SCRIPT_EARLY_TRANSFER *'
        }
        if (-not $caught) { throw ('R246_NATIVE_CONTROL_TRANSFER_ACCEPTED case=' + $case.Name) }
        $r246Rejected++
    }
    $r246Safe = $nativeFixture.Replace($r236Command, (
        '          Write-Output ''literal break continue''' + [Environment]::NewLine + $r236Command))
    Assert-NativeCi $r246Safe
    Write-Output ('R246_NATIVE_BREAK_CONTINUE_REJECTED cases=' + $r246Rejected + ' literal_control=1')
    Write-Output 'R235_CI_BINDING_NEGATIVES_PASS cases=15'
    Write-Output 'R230_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=9'
    Write-Output 'R233_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=11'
    Write-Output 'R234_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=13'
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

        '(?m)^          if \(\$LASTEXITCODE -ne 0\) \{ throw ''R297_GPU_REPLAY_NEGATIVE_FAILED'' \}
        '(?m)^          \$probe = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r257-victory-live\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$'
        '(?m)^      - name: R264 public API-set loader first-gap differential$'
        '(?m)^          \$apiSetProbe = @\(& cargo\.exe test --locked --offline --test import_contracts r264_ -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R263 bounded first-gap host export name differential$'
        '(?m)^          \$hostProbe = @\(& cargo\.exe test --locked --offline --test import_contracts r26 -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R261 bounded live DXGI telemetry differential$'
        '(?m)^          \$live = @\(& cargo\.exe test --locked --offline --test r256_gpu_fence_trace r261_ -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R262 sparse PE image header-only native differential$'
        '(?m)^          \$sparse = @\(& cargo\.exe test --locked --offline --test sparse_layout -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R264 Windows sparse virtual memory ownership differential$'
        '(?m)^          \$vm = @\(& cargo\.exe test --locked --offline --test sparse_vm -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R266 sparse PE raw-byte Win32 read-only differential$'
        '(?m)^          \$rawPages = @\(& cargo\.exe test --locked --offline --test sparse_raw_pages -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R268 exact PE Win64 six-argument indirect IAT differential$'
        '(?m)^          \$sixArgs = @\(& cargo\.exe test --locked --offline --test six_arg_import -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R269 fixed PE owned Win64 thread IAT differential$'
        '(?m)^          \$ownedThread = @\(& cargo\.exe test --locked --offline --test owned_thread_import -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R269 native GPU failure witness differential$'
        '(?m)^          \$fault = @\(& cargo\.exe test --locked --offline --test r256_gpu_fence_trace r269_native_gpu_failure_cannot_hide_behind_complete_success_receipt -- --exact --nocapture --test-threads=1\)$'
        '(?m)^      - name: R258 bounded WER fail-fast signature differential$'
        '(?m)^      - name: R260 bounded x64 minidump and CLI differential$'
        '(?m)^          \$wer = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r258-wer-crash\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$'
        '(?m)^      - name: R255 source-bound import contract audit differential$'
        '(?m)^          \$audit = @\(& cargo\.exe test --locked --offline --test import_contracts -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R255 first-uncovered import-coordinate differential$'
        '(?m)^          \$uncovered = @\(& cargo\.exe test --locked --offline --test import_symbols r255_first_non_candidate_location_is_redacted_and_never_admits_guest_code -- --exact --nocapture --test-threads=1\)$'
        '(?m)^      - name: R253 first-hop redacted import coverage differential$'
        '(?m)^          \$firstHop = @\(& cargo\.exe test --locked --offline --test import_symbols r253_first_hop_coverage_is_redacted_and_never_admits_guest_execution -- --exact --nocapture --test-threads=1\)$'
        '(?m)^      - name: R250 native Win64 virtual unwind and SDK layout oracle$',
        '(?m)^          \$layout = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r250-win64-context-layout\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$',
        '(?m)^          \$native = @\(& cargo\.exe test --locked --offline --test import_bridge r250_cli_reconstructs_native_prolog_body_and_epilog -- --nocapture --test-threads=1\)$',
        '(?m)^  windows-native:$',
        '(?m)^    needs: publication-policy$'
        '(?m)^    runs-on: windows-2022$'
        '(?m)^      - name: Exact native source identity$'
        '(?m)^      - name: Rust format$'
        '(?m)^      - name: Strict Rust Clippy$'
        '(?m)^      - name: Native Rust regression tests$'
        '(?m)^      - name: Cross-format Git blob SHA-1 and SHA-256$'
        '(?m)^      - name: Native executable build$'
        '(?m)^      - name: R285 source-bound native metadata CLI admission$'
        '(?m)^          \$coverage = @\(& \$exe coverage \$exe\)$'
        '(?m)^          \$triage = @\(& \$exe triage \$exe\)$'
        '(?m)^          Write-Output ''R285_NATIVE_CLI_SOURCE_BOUNDARY_PASS positives=2 negatives=1''$'
        '(?m)^      - name: R288 fail-closed owner admission mutation negative$'
        '(?m)^          pwsh -NoProfile -NonInteractive -File \./tests/r288-owner-title-admission\.ps1$'
        '(?m)^          if \(\$LASTEXITCODE -ne 0\) \{ throw ''R288_OWNER_ADMISSION_MUTATION_FAILED'' \}$'
        '(?m)^          Write-Output ''R288_OWNER_ADMISSION_MUTATION_CI_PASS''$'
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
        '(?m)^          \$budgetResults = @\(& cargo\.exe test --locked --offline --test work_budget -- --nocapture --test-threads=1\)$',
        '(?m)^      - name: R236 native DXGI budget ABI selftest$',
        '(?m)^          \$observedDxgi = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r236-dxgi-budget\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$',
        '(?m)^      - name: R237 changing DXGI budget admission differential$',
        '(?m)^          \$dynamicResults = @\(& cargo\.exe test --locked --offline --test dxgi_admission -- --nocapture --test-threads=1\)$',
        '(?m)^      - name: R240 native D3D12 copy fence selftest$',
        '(?m)^          \$d3d12Results = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r240-d3d12-lifetime\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$',
        '(?m)^      - name: R271 DXIL source-keyed precompile cache differential$',
        '(?m)^          \$cacheResults = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r271-precompile-cache\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$',
        '(?m)^      - name: R259 native DXIL compute selftest$',
        '(?m)^          \$computeResults = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r259-dxil-compute\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$'
    )
    foreach ($pattern in $required) {
        if ($nativeJob.Value -cnotmatch $pattern) { throw ('R211_NATIVE_CI_INCOMPLETE ' + $pattern) }
    }
    # The four cargo gates must run the exact commands, not an inert step name.
    foreach ($gate in @(
        @{ Name = 'Rust format'; Run = 'cargo fmt --all -- --check' }
        @{ Name = 'Strict Rust Clippy'; Run = 'cargo clippy --workspace --all-targets --locked -- -D warnings' }
        @{ Name = 'Native Rust regression tests'; Run = 'cargo test --workspace --locked -- --test-threads=1' }
        @{ Name = 'Native executable build'; Run = 'cargo build --workspace --locked' }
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
        @{ Name = 'R236 native DXGI budget ABI selftest'; Run = '          $observedDxgi = @(& pwsh -NoProfile -NonInteractive -File ./tests/r236-dxgi-budget.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R237 changing DXGI budget admission differential'; Run = '          $dynamicResults = @(& cargo.exe test --locked --offline --test dxgi_admission -- --nocapture --test-threads=1)' }
        @{ Name = 'R240 native D3D12 copy fence selftest'; Run = '          $d3d12Results = @(& pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R271 DXIL source-keyed precompile cache differential'; Run = '          $cacheResults = @(& pwsh -NoProfile -NonInteractive -File ./tests/r271-precompile-cache.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R259 native DXIL compute selftest'; Run = '          $computeResults = @(& pwsh -NoProfile -NonInteractive -File ./tests/r259-dxil-compute.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R250 native Win64 virtual unwind and SDK layout oracle'; Run = '          $layout = @(& pwsh -NoProfile -NonInteractive -File ./tests/r250-win64-context-layout.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R250 native Win64 virtual unwind and SDK layout oracle'; Run = '          $native = @(& cargo.exe test --locked --offline --test import_bridge r250_cli_reconstructs_native_prolog_body_and_epilog -- --nocapture --test-threads=1)' }
        @{ Name = 'R253 first-hop redacted import coverage differential'; Run = '          $firstHop = @(& cargo.exe test --locked --offline --test import_symbols r253_first_hop_coverage_is_redacted_and_never_admits_guest_execution -- --exact --nocapture --test-threads=1)' }
        @{ Name = 'R255 first-uncovered import-coordinate differential'; Run = '          $uncovered = @(& cargo.exe test --locked --offline --test import_symbols r255_first_non_candidate_location_is_redacted_and_never_admits_guest_code -- --exact --nocapture --test-threads=1)' }
        @{ Name = 'R255 source-bound import contract audit differential'; Run = '          $audit = @(& cargo.exe test --locked --offline --test import_contracts -- --nocapture --test-threads=1)' }
        @{ Name = 'R257 read-only external runtime observer selftest'; Run = '          $probe = @(& pwsh -NoProfile -NonInteractive -File ./tests/r257-victory-live.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R264 public API-set loader first-gap differential'; Run = '          $apiSetProbe = @(& cargo.exe test --locked --offline --test import_contracts r264_ -- --nocapture --test-threads=1)' }
        @{ Name = 'R263 bounded first-gap host export name differential'; Run = '          $hostProbe = @(& cargo.exe test --locked --offline --test import_contracts r26 -- --nocapture --test-threads=1)' }
        @{ Name = 'R261 bounded live DXGI telemetry differential'; Run = '          $live = @(& cargo.exe test --locked --offline --test r256_gpu_fence_trace r261_ -- --nocapture --test-threads=1)' }
        @{ Name = 'R262 sparse PE image header-only native differential'; Run = '          $sparse = @(& cargo.exe test --locked --offline --test sparse_layout -- --nocapture --test-threads=1)' }
        @{ Name = 'R264 Windows sparse virtual memory ownership differential'; Run = '          $vm = @(& cargo.exe test --locked --offline --test sparse_vm -- --nocapture --test-threads=1)' }
        @{ Name = 'R266 sparse PE raw-byte Win32 read-only differential'; Run = '          $rawPages = @(& cargo.exe test --locked --offline --test sparse_raw_pages -- --nocapture --test-threads=1)' }
        @{ Name = 'R268 exact PE Win64 six-argument indirect IAT differential'; Run = '          $sixArgs = @(& cargo.exe test --locked --offline --test six_arg_import -- --nocapture --test-threads=1)' }
        @{ Name = 'R269 fixed PE owned Win64 thread IAT differential'; Run = '          $ownedThread = @(& cargo.exe test --locked --offline --test owned_thread_import -- --nocapture --test-threads=1)' }
        @{ Name = 'R269 native GPU failure witness differential'; Run = '          $fault = @(& cargo.exe test --locked --offline --test r256_gpu_fence_trace r269_native_gpu_failure_cannot_hide_behind_complete_success_receipt -- --exact --nocapture --test-threads=1)' }
        @{ Name = 'R258 bounded WER fail-fast signature differential'; Run = '          $wer = @(& pwsh -NoProfile -NonInteractive -File ./tests/r258-wer-crash.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R260 bounded x64 minidump and CLI differential'; Run = '          $dump = @(& cargo.exe test --locked --offline --test minidump_fault -- --nocapture --test-threads=1)' }
    )) {
        $stepPattern = '(?ms)^      - name: ' + [regex]::Escape($gate.Name) + '\n.*?(?=^      - name:|\z)'
        $step = [regex]::Match($nativeJob.Value, $stepPattern)
        $runPattern = '(?m)^      - name: ' + [regex]::Escape($gate.Name) + '\n        shell: pwsh\n        run: \|\n          \$ErrorActionPreference = ''Stop''$'
        $commandPattern = '(?m)^' + [regex]::Escape($gate.Run) + '$'
        if (-not $step.Success -or $step.Value -cnotmatch $runPattern -or $step.Value -cnotmatch $commandPattern) {
            throw ('R235_NATIVE_STEP_COMMAND_MISPLACED ' + $gate.Name)
        }
        # R242: parse the actual PowerShell run block, not YAML text. A required
        # command being present does not imply it will execute before an exit.
        $marker = "        run: |`n"
        $markerAt = $step.Value.IndexOf($marker, [StringComparison]::Ordinal)
        if ($markerAt -lt 0) { throw ('R242_NATIVE_RUN_BLOCK_MISSING ' + $gate.Name) }
        $payload = $step.Value.Substring($markerAt + $marker.Length)
        $body = [System.Collections.Generic.List[string]]::new()
        foreach ($line in ($payload -split "`n")) {
            if ($line.StartsWith('          ')) {
                [void]$body.Add($line.Substring(10))
            } elseif ([string]::IsNullOrWhiteSpace($line)) {
                [void]$body.Add('')
            } else {
                break # A dedented YAML comment or next property ends the script.
            }
        }
        $tokens = $null
        $parseErrors = $null
        $scriptAst = [System.Management.Automation.Language.Parser]::ParseInput(
            ($body -join "`n"), [ref]$tokens, [ref]$parseErrors)
        if (@($parseErrors).Count -ne 0) {
            throw ('R242_NATIVE_RUN_SCRIPT_UNPARSEABLE ' + $gate.Name + ' reason=' +
                   (@($parseErrors | ForEach-Object { $_.Message }) -join ' | '))
        }
        $transfers = @($scriptAst.FindAll({
            param($node)
            ($node -is [System.Management.Automation.Language.ExitStatementAst]) -or
            ($node -is [System.Management.Automation.Language.ReturnStatementAst])
        }, $true))
        if ($transfers.Count -ne 0) {
            throw ('R242_NATIVE_SCRIPT_EARLY_SUCCESS ' + $gate.Name +
                   ' line=' + $transfers[0].Extent.StartLineNumber)
        }
        # R246: bare break/continue may end a PowerShell step with exit 0.
        # Reject such control transfers, including nested scriptblocks, in
        # these required native CI steps before checking direct command shape.
        $earlyTransfers = @($scriptAst.FindAll({
            param($node)
            ($node -is [System.Management.Automation.Language.BreakStatementAst]) -or
            ($node -is [System.Management.Automation.Language.ContinueStatementAst])
        }, $true))
        if ($earlyTransfers.Count -ne 0) {
            throw ('R246_NATIVE_SCRIPT_EARLY_TRANSFER ' + $gate.Name +
                   ' line=' + $earlyTransfers[0].Extent.StartLineNumber)
        }
        # R271: a top-level native exit + four exact test witnesses must
        # fail closed before reporting a shader precompile success.
        if ($gate.Name -ceq 'R271 DXIL source-keyed precompile cache differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                $_.Extent.Text.Contains('R271_PRECOMPILE_NATIVE_CI_FAILED')
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R271_PRECOMPILE_NATIVE_CI_FAILED')) {
                throw 'R271_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            foreach ($token in @('$LASTEXITCODE', '$cacheResults', '-cnotcontains',
                'R271_DXIL_PRECOMPILE_HIT_MISS_PASS cases=2',
                'R271_DXIL_PRECOMPILE_NO_REWRITE_PASS',
                'R271_DXIL_PRECOMPILE_INVALIDATION_PASS cases=3',
                'R271_DXIL_PRECOMPILE_NEGATIVES_PASS cases=4',
                'R272_SOURCE_PREPROCESSOR_NEGATIVES_PASS cases=2',
                'R279_DXIL_FORGED_DIGEST_MAGIC_NEGATIVE_PASS cases=1',
                'R280_DXBC_CONTAINER_SIZE_NEGATIVE_PASS cases=1',
                'R284_DXBC_PART_BOUNDS_NEGATIVES_PASS cases=2',
                'R285_DXBC_PART_SPAN_NEGATIVES_PASS cases=2',
                'R271_OWNED_TEST_SCRATCH_CLEANED')) {
                if (-not $condition.Contains($token)) {
                    throw ('R271_NATIVE_CI_GUARD_MISSING ' + $token)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R271_PRECOMPILE_NATIVE_CI_PASS'$") {
                throw 'R271_NATIVE_CI_SUCCESS_WITNESS_MISSING'
            }
        }
        # R244: a matching YAML source line is not an executable command.
        # The invocation must be one direct statement of this step's script.
        # Reject unreachable if/function bodies and text inside here-strings.
        $directCalls = @($scriptAst.EndBlock.Statements | Where-Object {
            ($_ -is [System.Management.Automation.Language.AssignmentStatementAst]) -and
            ($_.Extent.Text.Trim() -ceq $gate.Run.Trim())
        })
        if ($directCalls.Count -ne 1) {
            throw ('R244_NATIVE_REQUIRED_COMMAND_NOT_TOPLEVEL ' + $gate.Name)
        }
        if ($gate.Name -ceq 'R253 first-hop redacted import coverage differential') {
            $marker = 'R253_FIRST_HOP_REDACTED_CANDIDATE_PASS positives=1 negatives=2'
            $conditions = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains($marker))
            })
            if ($conditions.Count -ne 1 -or
                -not $conditions[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -or
                -not $conditions[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -or
                $conditions[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $conditions[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $conditions[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R253_NATIVE_FIRST_HOP_ORACLE_FAILED')) {
                throw 'R253_NATIVE_WITNESS_NOT_FAIL_CLOSED'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R253_FIRST_HOP_NATIVE_CI_PASS'$") {
                throw 'R253_NATIVE_SUCCESS_MARKER_MISSING'
            }
        }
        # R257 external process observer: CI must execute synthetic tests.
        # Missing child test or its witness is a failure, not advisory output.
        if ($gate.Name -ceq 'R257 read-only external runtime observer selftest') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R257_OBSERVER_CI_SELFTEST_FAILED'))
            })
            if ($guards.Count -ne 1 -or
                $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                -not ($guards[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('$probe') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R257_NATIVE_OBSERVER_CONTRACT_PASS cases=5')) -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R257_OBSERVER_CI_NOT_FAIL_CLOSED'
            }
        }
        if ($gate.Name -ceq 'R255 first-uncovered import-coordinate differential') {
            $marker = 'R255_FIRST_NON_CANDIDATE_DIFFERENTIAL_PASS cases=5'
            $conditions = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains($marker))
            })
            if ($conditions.Count -ne 1 -or
                -not $conditions[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -or
                -not $conditions[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -or
                $conditions[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $conditions[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $conditions[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R255_NATIVE_FIRST_DIFFERENCE_FAILED')) {
                throw 'R255_NATIVE_WITNESS_NOT_FAIL_CLOSED'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R255_FIRST_UNCOVERED_NATIVE_CI_PASS'$") {
                throw 'R255_NATIVE_SUCCESS_MARKER_MISSING'
            }
        }
        # R258: WER parser uses synthetic input only. Require a checked,
        # top-level child-process exit and the exact bounded report witness.
        if ($gate.Name -ceq 'R258 bounded WER fail-fast signature differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R258_WER_CI_DIFFERENTIAL_FAILED'))
            })
            if ($guards.Count -ne 1 -or
                $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                -not ($guards[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('$wer') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R258_NATIVE_WER_CONTRACT_PASS cases=9')) -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R258_WER_NATIVE_CI_NOT_FAIL_CLOSED'
            }
        }
        # R261: the actual native Rust test must emit two assertions and
        # its failure must be a top-level throw, not advisory stdout.
        if ($gate.Name -ceq 'R261 bounded live DXGI telemetry differential') {
            $conditions = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R261_GPU_LIVE_CI_FAILED'))
            })
            if ($conditions.Count -ne 1 -or
                $conditions[0].Clauses.Count -ne 1 -or
                $null -ne $conditions[0].ElseClause -or
                -not ($conditions[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -and
                      $conditions[0].Clauses[0].Item1.Extent.Text.Contains('$live') -and
                      $conditions[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $conditions[0].Clauses[0].Item1.Extent.Text.Contains('R261_LIVE_DXGI_FIELDS_REJECTED cases=4') -and
                      $conditions[0].Clauses[0].Item1.Extent.Text.Contains('R261_LIVE_OVERBUDGET_ALLOWED cases=1')) -or
                $conditions[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $conditions[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R261_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R261_GPU_LIVE_NATIVE_CI_PASS'$") {
                throw 'R261_NATIVE_SUCCESS_MARKER_MISSING'
            }
        }
        # R264: public API-set lookup is advisory only. Require actual native
        # execution, exact witnesses and a top-level fail-closed throw.
        if ($gate.Name -ceq 'R264 public API-set loader first-gap differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R264_APISET_NATIVE_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R264_APISET_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            foreach ($requiredToken in @('$LASTEXITCODE', '$apiSetProbe', '-notlike',
                'R264_SINGLE_SCAN_FIRST_GAP_PASS',
                'R264_APISET_LOADER_NAME_ONLY_PASS',
                'R264_V110_PUBLIC_APISET_LOADER_PASS',
                'R264_APISET_CASE_MODULE_ORDINAL_NEGATIVES_PASS cases=4',
                'R264_CORRUPT_IAT_NO_PARTIAL_OBSERVATION_PASS')) {
                if (-not $condition.Contains($requiredToken)) {
                    throw ('R264_APISET_NATIVE_CI_GUARD_MISSING ' + $requiredToken)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R264_APISET_NATIVE_CI_PASS'$") {
                throw 'R264_APISET_NATIVE_CI_SUCCESS_MARKER_MISSING'
            }
        }
        # R263: required native host-name probe must actually execute, fail on
        # child nonzero or any missing positive/negative witness, and throw.
        if ($gate.Name -ceq 'R263 bounded first-gap host export name differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R263_HOST_NAME_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R263_NATIVE_HOST_NAME_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            foreach ($requiredToken in @('$LASTEXITCODE', '$hostProbe', '-notlike',
                'R263_PUBLIC_HOST_NAME_ONLY_PASS',
                'R263_WRONG_CASE_MODULE_ORDINAL_REJECTED cases=3',
                'R263_LATE_CORRUPT_IAT_NO_RECEIPT_PASS',
                'R264_SINGLE_VALIDATED_IMPORT_PASS',
                'R264_LATE_INVALID_IAT_NO_ADVISORY_PASS')) {
                if (-not $condition.Contains($requiredToken)) {
                    throw ('R263_NATIVE_HOST_NAME_GUARD_MISSING ' + $requiredToken)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R263_FIRST_GAP_HOST_NAME_CI_PASS'$") {
                throw 'R263_NATIVE_HOST_NAME_SUCCESS_MARKER_MISSING'
            }
        }
        # R260: checked native x64 synthetic dump/CLI test must execute.
        # Validate an enabled top-level native child exit and all three
        # independent witness markers; YAML text alone is insufficient.
        if ($gate.Name -ceq 'R260 bounded x64 minidump and CLI differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R260_MINIDUMP_CI_DIFFERENTIAL_FAILED'))
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R260_MINIDUMP_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            foreach ($requiredMarker in @('$LASTEXITCODE', '$dump', '-notlike',
                'R260_MINIDUMP_SYNTHETIC_PASS cases=9 negatives=8',
                'R260_MINIDUMP_CLI_ROUNDTRIP_PASS',
                'R260_MINIDUMP_CLI_BAD_MAGIC_REJECTED_PASS')) {
                if (-not $condition.Contains($requiredMarker)) {
                    throw ('R260_MINIDUMP_NATIVE_GUARD_MISSING ' + $requiredMarker)
                }
            }
        }
        # R266: source-bind native raw-page materialization to four exact
        # hardware-executed witnesses and a top-level failure guard.
        if ($gate.Name -ceq 'R266 sparse PE raw-byte Win32 read-only differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R266_NATIVE_RAW_PAGE_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or
                $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                -not ($guards[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('$rawPages') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R266_RAW_PAGE_ORACLE_PASS reserved=201326592 committed=12288 pages=3 guest_executed=0') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R266_FILE_METADATA_NEGATIVES_PASS cases=5') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R266_PAGE_PRECOMMIT_NEGATIVES_PASS cases=7') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R266_PAGE_COPY_RELEASE_PASS cycles=64 guest_executed=0')) -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R266_NATIVE_RAW_PAGE_CI_FAILED')) {
                throw 'R266_NATIVE_RAW_PAGE_CI_NOT_FAIL_CLOSED'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R266_NATIVE_RAW_PAGE_CI_PASS cases=4'$") {
                throw 'R266_NATIVE_RAW_PAGE_CI_WITNESS_MISSING'
            }
        }
        # R268: machine-code Win64 six-argument native execution must be
        # top-level, exit-checked and bound to all three independent witnesses.
        if ($gate.Name -ceq 'R268 exact PE Win64 six-argument indirect IAT differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R268_SIX_ARG_NATIVE_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R268_SIX_ARG_NATIVE_CI_FAILED')) {
                throw 'R268_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            # Exact harness lines, not wildcard substrings: cases=100 must
            # never satisfy a cases=10 witness on a green cargo invocation.
            foreach ($requiredMarker in @(
                '$LASTEXITCODE -ne 0',
                '($sixArgs -cnotcontains ''test r268_six_win64_arguments_survive_indirect_iat_call ... R268_SIX_ARG_IAT_NATIVE_PASS cases=10'')',
                '($sixArgs -cnotcontains ''test r268_nonallowlisted_machine_and_import_mutations_are_rejected ... R268_SIX_ARG_MUTANTS_REJECTED cases=12'')',
                '($sixArgs -cnotcontains ''test r268_repeat_native_wx_iat_and_unwind_lifetimes ... R268_SIX_ARG_LIFETIME_PASS iterations=32'')'
            )) {
                if (-not $condition.Contains($requiredMarker)) {
                    throw ('R269_NATIVE_CI_EXACT_WITNESS_MISSING ' + $requiredMarker)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R268_SIX_ARG_CI_PASS cases=3'$") {
                throw 'R268_NATIVE_CI_SUCCESS_MARKER_MISSING'
            }
        }
        # R269: enforce exit and all three witnesses on the same top-level
        # failing branch, not merely a positive marker in a log comment.
        if ($gate.Name -ceq 'R269 fixed PE owned Win64 thread IAT differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R269_OWNED_THREAD_IAT_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R269_OWNED_THREAD_IAT_CI_FAILED')) {
                throw 'R269_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            foreach ($marker in @(
                '$LASTEXITCODE', '$ownedThread', '-notlike',
                'R269_GUEST_IAT_OWNED_THREAD_PASS cases=4',
                'R269_GUEST_IAT_NEGATIVES_PASS cases=15',
                'R269_GUEST_IAT_THREAD_LIFETIME_PASS iterations=32'
            )) {
                if (-not $condition.Contains($marker)) {
                    throw ('R269_NATIVE_CI_REQUIRED_MARKER_MISSING ' + $marker)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R269_OWNED_THREAD_IAT_NATIVE_CI_PASS cases=3'$") {
                throw 'R269_NATIVE_CI_SUCCESS_MARKER_MISSING'
            }
        }
        # R269: native GPU fault evidence must be a top-level, fail-closed
        # test with an exit check and its exact negative witness.
        if ($gate.Name -ceq 'R269 native GPU failure witness differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R269_NATIVE_GPU_FAULT_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R269_NATIVE_GPU_FAULT_CI_FAILED')) {
                throw 'R269_NATIVE_GPU_FAULT_CI_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            foreach ($token in @('$LASTEXITCODE', '$fault', '-notlike',
                'R269_GPU_FAULT_WITNESS_NEGATIVES_PASS cases=10')) {
                if (-not $condition.Contains($token)) {
                    throw ('R269_GPU_FAULT_CI_GUARD_MISSING ' + $token)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R269_NATIVE_GPU_FAULT_CI_PASS'$") {
                throw 'R269_GPU_FAULT_CI_WITNESS_MISSING'
            }
        }
        # R264: source-bind all four native OS page-state witnesses to an
        # actual top-level guard that throws on native failure or missing output.
        if ($gate.Name -ceq 'R264 Windows sparse virtual memory ownership differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R264_SPARSE_VM_NATIVE_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or
                $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                -not ($guards[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('$vm') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R264_VIRTUAL_RESERVE_SELECTIVE_COMMIT_PASS reserved=201326592 committed=8192') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R264_PRECOMMIT_FAIL_CLOSED_PASS negatives=7') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R264_MALFORMED_RESERVATION_REJECTED cases=5') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R264_RELEASE_CYCLES_PASS cycles=32 guest_executed=0')) -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R264_SPARSE_VM_NATIVE_CI_FAILED')) {
                throw 'R264_SPARSE_VM_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R264_SPARSE_VM_NATIVE_CI_PASS cases=4'$") {
                throw 'R264_SPARSE_VM_SUCCESS_MARKER_MISSING'
            }
        }
        # R262: the native Rust executable test must run and report four
        # unique observations before a source-bound CI success witness.
        if ($gate.Name -ceq 'R262 sparse PE image header-only native differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R262_SPARSE_NATIVE_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or
                $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                -not ($guards[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('$sparse') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R262_LARGE_LAYOUT_CLI_PASS') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R262_SPARSE_NEGATIVES_PASS cases=7') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R262_HEADER_ONLY_PLAN_PASS file_virtual=1073741824 header_read_limit=2048') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R262_REORDERED_NONOVERLAP_PASS')) -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R262_SPARSE_NATIVE_CI_FAILED')) {
                throw 'R262_SPARSE_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R262_SPARSE_NATIVE_CI_PASS cases=4'$") {
                throw 'R262_SPARSE_SUCCESS_MARKER_MISSING'
            }
        }
        # R255: audit witnesses must come from one directly executed test,
        # with nonzero native exit or absent result causing a top-level throw.
        if ($gate.Name -ceq 'R255 source-bound import contract audit differential') {
            $r255Markers = @(
                'R253_CONTRACT_FIRST_GAP_CLI_PASS'
                'R253_LATE_INVALID_ORDINAL_NO_PARTIAL_RECEIPT_PASS'
                'R253_DLL_CASE_AND_SYMBOL_CASE_DIFFERENTIAL_PASS'
                'R253_MALFORMED_IAT_NO_PARTIAL_RECEIPT_PASS'
                'R253_SHARED_PARSER_DIFFERENTIAL_PASS positives=2 negatives=2'
                'R256_APISET_BOOST_FIRST_IMPORT_PASS'
                'R256_APISET_CASE_VERSION_DIFFERENTIAL_PASS'
                'R256_ALL_KNOWN_APISET_STILL_NO_BOOT_PASS'
                'R256_APISET_ORDINAL_NO_INFERRED_NAME_PASS'
                'R256_APISET_LATE_INVALID_NO_PARTIAL_REPORT_PASS'
                'R257_APISET_PID_TID_SHARED_FIRST_HOP_PASS'
                'R257_APISET_PID_TID_NEGATIVES_PASS'
            )
            $assignments = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.AssignmentStatementAst]) -and
                ($_.Left.Extent.Text -ceq '$r255ExpectedMarkers')
            })
            if ($assignments.Count -ne 1) { throw 'R255_MARKER_SET_NOT_TOPLEVEL' }
            foreach ($marker in $r255Markers) {
                if (-not $assignments[0].Extent.Text.Contains("'" + $marker + "'")) {
                    throw ('R255_REQUIRED_MARKER_MISSING ' + $marker)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R256_APISET_TYPED_CONTRACT_CI_PASS cases=5'$") {
                throw 'R256_NATIVE_SUCCESS_MARKER_MISSING'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R257_APISET_PID_TID_CI_PASS cases=2'$") {
                throw 'R257_NATIVE_SUCCESS_MARKER_MISSING'
            }
            $nativeExit = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R255_IMPORT_CONTRACT_NATIVE_TEST_FAILED'))
            })
            if ($nativeExit.Count -ne 1 -or
                $nativeExit[0].Clauses.Count -ne 1 -or
                $null -ne $nativeExit[0].ElseClause -or
                $nativeExit[0].Clauses[0].Item1.Extent.Text -cnotmatch '\$LASTEXITCODE\s+-ne\s+0' -or
                $nativeExit[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $nativeExit[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R255_NATIVE_EXIT_NOT_FAIL_CLOSED'
            }
            $loops = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.ForEachStatementAst]) -and
                ($_.Extent.Text.Contains('foreach ($marker in $r255ExpectedMarkers)'))
            })
            if ($loops.Count -ne 1 -or $loops[0].Body.Statements.Count -ne 1 -or
                $loops[0].Body.Statements[0] -isnot [System.Management.Automation.Language.IfStatementAst]) {
                throw 'R255_MARKER_LOOP_NOT_TOPLEVEL'
            }
            $markerIf = $loops[0].Body.Statements[0]
            if ($markerIf.Clauses.Count -ne 1 -or
                $null -ne $markerIf.ElseClause -or
                -not ($markerIf.Clauses[0].Item1.Extent.Text.Contains('$audit') -and
                      $markerIf.Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $markerIf.Clauses[0].Item1.Extent.Text.Contains('$marker')) -or
                $markerIf.Clauses[0].Item2.Statements.Count -ne 1 -or
                $markerIf.Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $markerIf.Clauses[0].Item2.Statements[0].Extent.Text.Contains('R255_IMPORT_CONTRACT_WITNESS_MISSING')) {
                throw 'R255_MARKER_MISSING_NOT_FAIL_CLOSED'
            }
        }
        # R252: the R250 marker check must run at the top level of the
        # exact R234 native Windows step, after the real integration command.
        if ($gate.Name -ceq 'R234 fixed Win64 synthetic IAT callback differential') {
            $r250Markers = @(
                'R250_TWO_IMPORT_WIN64_ABI_PASS cases=6'
                'R250_TWO_IMPORT_MUTANTS_REJECTED cases=15'
                'R250_CLI_TWO_IMPORT_PASS positives=6 negatives=5'
                'R250_WIN32_HOST_IAT_NATIVE_PASS'
                'R250_HOST_IMPORT_MUTANTS_REJECTED cases=8'
                'R250_WIN32_HOST_IAT_CLI_PASS positives=1 negatives=2'
                'R250_NAMED_PID_HOST_ABI_PASS cases=6 negatives=8'
                'R250_CLI_PID_HOST_IAT_PASS positives=4 negatives=4'
            )
            $assignments = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.AssignmentStatementAst]) -and
                ($_.Left.Extent.Text -ceq '$r250ExpectedMarkers')
            })
            if ($assignments.Count -ne 1) {
                throw 'R252_R250_MARKER_ASSIGNMENT_NOT_TOPLEVEL'
            }
            foreach ($marker in $r250Markers) {
                if (-not $assignments[0].Extent.Text.Contains("'" + $marker + "'")) {
                    throw ('R252_R250_MARKER_MISSING ' + $marker)
                }
            }
            $loops = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.ForEachStatementAst]) -and
                ($_.Extent.Text.Contains('foreach ($marker in $r250ExpectedMarkers)')) -and
                ($_.Extent.Text.Contains('$bridgeResults')) -and
                ($_.Extent.Text.Contains('R250_REQUIRED_MARKER_MISSING'))
            })
            if ($loops.Count -ne 1) {
                throw 'R252_R250_ASSERTION_NOT_TOPLEVEL'
            }
            $loopBody = @($loops[0].Body.Statements)
            if ($loopBody.Count -ne 1 -or
                $loopBody[0] -isnot [System.Management.Automation.Language.IfStatementAst]) {
                throw 'R252_R250_IF_CHECK_NOT_DIRECT'
            }
            $ifAst = $loopBody[0]
            if ($ifAst.Clauses.Count -ne 1 -or $null -ne $ifAst.ElseClause) {
                throw 'R252_R250_IF_BRANCH_CHANGED'
            }
            $condition = $ifAst.Clauses[0].Item1.Extent.Text
            if (-not ($condition.Contains('$bridgeResults') -and
                      $condition.Contains('-notlike') -and
                      $condition.Contains('$marker'))) {
                throw 'R252_R250_CONDITION_CHANGED'
            }
            $ifBody = @($ifAst.Clauses[0].Item2.Statements)
            if ($ifBody.Count -ne 1 -or
                $ifBody[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $ifBody[0].Extent.Text.Contains('R250_REQUIRED_MARKER_MISSING')) {
                throw 'R252_R250_THROW_MISSING'
            }

            # R259: two new native execution witnesses must be produced by
            # the direct R234 bridge command and asserted in its own script.
            $r259Required = @(
                'R259_APISET_NATIVE_TWO_IMPORT_PASS'
                'R259_APISET_NEGATIVE_PASS mutants=7 oversized=1'
                'R259_APISET_LIFETIMES_PASS serial=256 parallel=256'
            )
            $r259Sets = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.AssignmentStatementAst]) -and
                ($_.Left.Extent.Text -ceq '$r259ExpectedMarkers')
            })
            if ($r259Sets.Count -ne 1) { throw 'R259_MARKER_ASSIGNMENT_NOT_TOPLEVEL' }
            foreach ($marker in $r259Required) {
                if (-not $r259Sets[0].Extent.Text.Contains("'" + $marker + "'")) {
                    throw ('R259_REQUIRED_MARKER_NOT_IN_SET ' + $marker)
                }
            }
            $r259Loops = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.ForEachStatementAst]) -and
                ($_.Extent.Text.Contains('foreach ($marker in $r259ExpectedMarkers)'))
            })
            if ($r259Loops.Count -ne 1 -or
                $r259Loops[0].Body.Statements.Count -ne 1 -or
                $r259Loops[0].Body.Statements[0] -isnot [System.Management.Automation.Language.IfStatementAst]) {
                throw 'R259_REQUIRED_LOOP_NOT_TOPLEVEL'
            }
            $r259If = $r259Loops[0].Body.Statements[0]
            if ($r259If.Clauses.Count -ne 1 -or $null -ne $r259If.ElseClause -or
                -not ($r259If.Clauses[0].Item1.Extent.Text.Contains('$bridgeResults') -and
                      $r259If.Clauses[0].Item1.Extent.Text.Contains('$marker') -and
                      $r259If.Clauses[0].Item1.Extent.Text.Contains('-notlike')) -or
                $r259If.Clauses[0].Item2.Statements.Count -ne 1 -or
                $r259If.Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $r259If.Clauses[0].Item2.Statements[0].Extent.Text.Contains('R259_REQUIRED_MARKER_MISSING')) {
                throw 'R259_MARKER_GATE_NOT_FAIL_CLOSED'
            }
            $r259Success = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_.Extent.Text.Trim() -ceq "Write-Output 'R259_APISET_NATIVE_CI_PASS cases=3'")
            })
            if ($r259Success.Count -ne 1) { throw 'R259_SUCCESS_WITNESS_NOT_TOPLEVEL' }
        }
    }
    # R244 must be checked in the same enabled R240 native compile/run step.
    $fenceStep = [regex]::Match($nativeJob.Value, '(?ms)^      - name: R240 native D3D12 copy fence selftest\n.*?(?=^      - name:|\z)')
    $fenceMarker = '              ''R244_FAIL_CLOSED_DIFFERENTIAL_PASS negatives=4 positive=1'','
    if (-not $fenceStep.Success -or -not @($fenceStep.Value.Split([char]10) | Where-Object { $_ -ceq $fenceMarker }).Count) {
        throw 'R244_FAIL_CLOSED_MARKER_NOT_BOUND_TO_NATIVE_GATE'
    }
    $r250Step = [regex]::Match($nativeJob.Value, '(?ms)^      - name: R250 native Win64 virtual unwind and SDK layout oracle\n.*?(?=^      - name:|\z)')
    if (-not $r250Step.Success -or
        $r250Step.Value -cnotmatch "(?m)^          Write-Output 'R250_NATIVE_UNWIND_CI_PASS'$") {
        throw 'R250_NATIVE_WITNESS_NOT_BOUND_TO_STEP'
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
        'on:'
        '  push:'
        '    branches: [main]'
        '  pull_request:'
        '    branches: [main]'
        '  workflow_dispatch:'
        '  windows-native:'
        '    needs: publication-policy'
        '    runs-on: windows-2022'
        '      - name: Exact native source identity'
        '      - name: Rust format'
        '        run: cargo fmt --all -- --check'
        '      - name: Strict Rust Clippy'
        '        run: cargo clippy --workspace --all-targets --locked -- -D warnings'
        '      - name: Native Rust regression tests'
        '        run: cargo test --workspace --locked -- --test-threads=1'
        '      - name: Cross-format Git blob SHA-1 and SHA-256'
        '      - name: Native executable build'
        '        run: cargo build --workspace --locked'
        '      - name: R285 source-bound native metadata CLI admission'
        '        shell: pwsh'
        '        run: |'
        '          $coverage = @(& $exe coverage $exe)'
        '          $triage = @(& $exe triage $exe)'
        '          Write-Output ''R285_NATIVE_CLI_SOURCE_BOUNDARY_PASS positives=2 negatives=1'''
        '      - name: R288 fail-closed owner admission mutation negative'
        '        shell: pwsh'
        '        run: |'
        '          pwsh -NoProfile -NonInteractive -File ./tests/r288-owner-title-admission.ps1'
        '          if ($LASTEXITCODE -ne 0) { throw ''R288_OWNER_ADMISSION_MUTATION_FAILED'' }'
        '          Write-Output ''R288_OWNER_ADMISSION_MUTATION_CI_PASS'''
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
        '          $r250ExpectedMarkers = @('
        '              ''R250_TWO_IMPORT_WIN64_ABI_PASS cases=6'','
        '              ''R250_TWO_IMPORT_MUTANTS_REJECTED cases=15'','
        '              ''R250_CLI_TWO_IMPORT_PASS positives=6 negatives=5'','
        '              ''R250_WIN32_HOST_IAT_NATIVE_PASS'','
        '              ''R250_HOST_IMPORT_MUTANTS_REJECTED cases=8'','
        '              ''R250_WIN32_HOST_IAT_CLI_PASS positives=1 negatives=2'','
        '              ''R250_NAMED_PID_HOST_ABI_PASS cases=6 negatives=8'','
        '              ''R250_CLI_PID_HOST_IAT_PASS positives=4 negatives=4'''
        '          )'
        '          foreach ($marker in $r250ExpectedMarkers) {'
        '            if (($bridgeResults -join "`n") -notlike (''*'' + $marker + ''*'')) {'
        '              throw (''R250_REQUIRED_MARKER_MISSING '' + $marker)'
        '            }'
        '          }'
        '          $r259ExpectedMarkers = @('
        '              ''R259_APISET_NATIVE_TWO_IMPORT_PASS'','
        '              ''R259_APISET_NEGATIVE_PASS mutants=7 oversized=1'','
        '              ''R259_APISET_LIFETIMES_PASS serial=256 parallel=256'''
        '          )'
        '          foreach ($marker in $r259ExpectedMarkers) {'
        '            if (($bridgeResults -join [Environment]::NewLine) -notlike (''*'' + $marker + ''*'')) {'
        '              throw (''R259_REQUIRED_MARKER_MISSING '' + $marker)'
        '            }'
        '          }'
        '          Write-Output ''R259_APISET_NATIVE_CI_PASS cases=3'''
        '      - name: R235 bounded host work budget differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $budgetResults = @(& cargo.exe test --locked --offline --test work_budget -- --nocapture --test-threads=1)'
        '      - name: R236 native DXGI budget ABI selftest'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $observedDxgi = @(& pwsh -NoProfile -NonInteractive -File ./tests/r236-dxgi-budget.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '      - name: R237 changing DXGI budget admission differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $dynamicResults = @(& cargo.exe test --locked --offline --test dxgi_admission -- --nocapture --test-threads=1)'
        '      - name: R240 native D3D12 copy fence selftest'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $d3d12Results = @(& pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '          $r244ExpectedMarkers = @('
        '              ''R244_FAIL_CLOSED_DIFFERENTIAL_PASS negatives=4 positive=1'','
        '              ''R240_NATIVE_D3D12_CI_SELFTEST_PASS'''
        '          )'
        '      - name: R271 DXIL source-keyed precompile cache differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $cacheResults = @(& pwsh -NoProfile -NonInteractive -File ./tests/r271-precompile-cache.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '          if ($LASTEXITCODE -ne 0 -or $cacheResults -cnotcontains ''R271_DXIL_PRECOMPILE_HIT_MISS_PASS cases=2'' -or $cacheResults -cnotcontains ''R271_DXIL_PRECOMPILE_NO_REWRITE_PASS'' -or $cacheResults -cnotcontains ''R271_DXIL_PRECOMPILE_INVALIDATION_PASS cases=3'' -or $cacheResults -cnotcontains ''R271_DXIL_PRECOMPILE_NEGATIVES_PASS cases=4'' -or $cacheResults -cnotcontains ''R272_SOURCE_PREPROCESSOR_NEGATIVES_PASS cases=2'' -or $cacheResults -cnotcontains ''R279_DXIL_FORGED_DIGEST_MAGIC_NEGATIVE_PASS cases=1'' -or $cacheResults -cnotcontains ''R280_DXBC_CONTAINER_SIZE_NEGATIVE_PASS cases=1'' -or $cacheResults -cnotcontains ''R284_DXBC_PART_BOUNDS_NEGATIVES_PASS cases=2'' -or $cacheResults -cnotcontains ''R285_DXBC_PART_SPAN_NEGATIVES_PASS cases=2'' -or $cacheResults -cnotcontains ''R271_OWNED_TEST_SCRATCH_CLEANED'') {'
        '            throw ''R271_PRECOMPILE_NATIVE_CI_FAILED'''
        '          }'
        '          $cacheResults | ForEach-Object { Write-Output $_ }'
        '          Write-Output ''R271_PRECOMPILE_NATIVE_CI_PASS'''
        '      - name: R259 native DXIL compute selftest'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $computeResults = @(& pwsh -NoProfile -NonInteractive -File ./tests/r259-dxil-compute.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '      - name: R250 native Win64 virtual unwind and SDK layout oracle'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $layout = @(& pwsh -NoProfile -NonInteractive -File ./tests/r250-win64-context-layout.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '          $native = @(& cargo.exe test --locked --offline --test import_bridge r250_cli_reconstructs_native_prolog_body_and_epilog -- --nocapture --test-threads=1)'
        '          Write-Output ''R250_NATIVE_UNWIND_CI_PASS'''
        '      - name: R253 first-hop redacted import coverage differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $firstHop = @(& cargo.exe test --locked --offline --test import_symbols r253_first_hop_coverage_is_redacted_and_never_admits_guest_execution -- --exact --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($firstHop -join "`n") -notlike ''*R253_FIRST_HOP_REDACTED_CANDIDATE_PASS positives=1 negatives=2*'')) {'
        '            throw ''R253_NATIVE_FIRST_HOP_ORACLE_FAILED'''
        '          }'
        '          Write-Output ''R253_FIRST_HOP_NATIVE_CI_PASS'''
        '      - name: R255 first-uncovered import-coordinate differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $uncovered = @(& cargo.exe test --locked --offline --test import_symbols r255_first_non_candidate_location_is_redacted_and_never_admits_guest_code -- --exact --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($uncovered -join "`n") -notlike ''*R255_FIRST_NON_CANDIDATE_DIFFERENTIAL_PASS cases=5*'')) {'
        '            throw ''R255_NATIVE_FIRST_DIFFERENCE_FAILED'''
        '          }'
        '          Write-Output ''R255_FIRST_UNCOVERED_NATIVE_CI_PASS'''
        '      - name: R255 source-bound import contract audit differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $audit = @(& cargo.exe test --locked --offline --test import_contracts -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0) { throw ''R255_IMPORT_CONTRACT_NATIVE_TEST_FAILED'' }'
        '          $r255ExpectedMarkers = @('
        '              ''R253_CONTRACT_FIRST_GAP_CLI_PASS'','
        '              ''R253_LATE_INVALID_ORDINAL_NO_PARTIAL_RECEIPT_PASS'','
        '              ''R253_DLL_CASE_AND_SYMBOL_CASE_DIFFERENTIAL_PASS'','
        '              ''R253_MALFORMED_IAT_NO_PARTIAL_RECEIPT_PASS'','
        '              ''R253_SHARED_PARSER_DIFFERENTIAL_PASS positives=2 negatives=2'','
        '              ''R256_APISET_BOOST_FIRST_IMPORT_PASS'','
        '              ''R256_APISET_CASE_VERSION_DIFFERENTIAL_PASS'','
        '              ''R256_ALL_KNOWN_APISET_STILL_NO_BOOT_PASS'','
        '              ''R256_APISET_ORDINAL_NO_INFERRED_NAME_PASS'','
        '              ''R256_APISET_LATE_INVALID_NO_PARTIAL_REPORT_PASS'','
        '              ''R257_APISET_PID_TID_SHARED_FIRST_HOP_PASS'','
        '              ''R257_APISET_PID_TID_NEGATIVES_PASS'''
        '          )'
        '          foreach ($marker in $r255ExpectedMarkers) {'
        '            if (($audit -join "`n") -notlike (''*'' + $marker + ''*'')) {'
        '              throw (''R255_IMPORT_CONTRACT_WITNESS_MISSING '' + $marker)'
        '            }'
        '          }'
        '          Write-Output ''R255_IMPORT_CONTRACT_CI_PASS cases=5'''
        '          Write-Output ''R256_APISET_TYPED_CONTRACT_CI_PASS cases=5'''
        '          Write-Output ''R257_APISET_PID_TID_CI_PASS cases=2'''
        '      - name: R257 read-only external runtime observer selftest'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $probe = @(& pwsh -NoProfile -NonInteractive -File ./tests/r257-victory-live.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '          if ($LASTEXITCODE -ne 0 -or (($probe -join "`n") -notlike ''*R257_NATIVE_OBSERVER_CONTRACT_PASS cases=5*'')) {'
        '            throw ''R257_OBSERVER_CI_SELFTEST_FAILED'''
        '          }'
        '      - name: R264 public API-set loader first-gap differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $apiSetProbe = @(& cargo.exe test --locked --offline --test import_contracts r264_ -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($apiSetProbe -join [Environment]::NewLine) -notlike ''*R264_SINGLE_SCAN_FIRST_GAP_PASS*'') -or (($apiSetProbe -join [Environment]::NewLine) -notlike ''*R264_APISET_LOADER_NAME_ONLY_PASS*'') -or (($apiSetProbe -join [Environment]::NewLine) -notlike ''*R264_V110_PUBLIC_APISET_LOADER_PASS*'') -or (($apiSetProbe -join [Environment]::NewLine) -notlike ''*R264_APISET_CASE_MODULE_ORDINAL_NEGATIVES_PASS cases=4*'') -or (($apiSetProbe -join [Environment]::NewLine) -notlike ''*R264_CORRUPT_IAT_NO_PARTIAL_OBSERVATION_PASS*'')) {'
        '            throw ''R264_APISET_NATIVE_CI_FAILED'''
        '          }'
        '          Write-Output ''R264_APISET_NATIVE_CI_PASS'''
        '      - name: R263 bounded first-gap host export name differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $hostProbe = @(& cargo.exe test --locked --offline --test import_contracts r26 -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($hostProbe -join [Environment]::NewLine) -notlike ''*R263_PUBLIC_HOST_NAME_ONLY_PASS*'') -or (($hostProbe -join [Environment]::NewLine) -notlike ''*R263_WRONG_CASE_MODULE_ORDINAL_REJECTED cases=3*'') -or (($hostProbe -join [Environment]::NewLine) -notlike ''*R263_LATE_CORRUPT_IAT_NO_RECEIPT_PASS*'') -or (($hostProbe -join [Environment]::NewLine) -notlike ''*R264_SINGLE_VALIDATED_IMPORT_PASS*'') -or (($hostProbe -join [Environment]::NewLine) -notlike ''*R264_LATE_INVALID_IAT_NO_ADVISORY_PASS*'')) {'
        '            throw ''R263_HOST_NAME_CI_FAILED'''
        '          }'
        '          Write-Output ''R263_FIRST_GAP_HOST_NAME_CI_PASS'''
        '      - name: R261 bounded live DXGI telemetry differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $live = @(& cargo.exe test --locked --offline --test r256_gpu_fence_trace r261_ -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($live -join "`n") -notlike ''*R261_LIVE_DXGI_FIELDS_REJECTED cases=4*'') -or (($live -join "`n") -notlike ''*R261_LIVE_OVERBUDGET_ALLOWED cases=1*'')) {'
        '            throw ''R261_GPU_LIVE_CI_FAILED'''
        '          }'
        '          Write-Output ''R261_GPU_LIVE_NATIVE_CI_PASS'''
        '      - name: R262 sparse PE image header-only native differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $sparse = @(& cargo.exe test --locked --offline --test sparse_layout -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($sparse -join [Environment]::NewLine) -notlike ''*R262_LARGE_LAYOUT_CLI_PASS*'') -or (($sparse -join [Environment]::NewLine) -notlike ''*R262_SPARSE_NEGATIVES_PASS cases=7*'') -or (($sparse -join [Environment]::NewLine) -notlike ''*R262_HEADER_ONLY_PLAN_PASS file_virtual=1073741824 header_read_limit=2048*'') -or (($sparse -join [Environment]::NewLine) -notlike ''*R262_REORDERED_NONOVERLAP_PASS*'')) {'
        '            throw ''R262_SPARSE_NATIVE_CI_FAILED'''
        '          }'
        '          Write-Output ''R262_SPARSE_NATIVE_CI_PASS cases=4'''
        '      - name: R264 Windows sparse virtual memory ownership differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $vm = @(& cargo.exe test --locked --offline --test sparse_vm -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($vm -join [Environment]::NewLine) -notlike ''*R264_VIRTUAL_RESERVE_SELECTIVE_COMMIT_PASS reserved=201326592 committed=8192*'') -or (($vm -join [Environment]::NewLine) -notlike ''*R264_PRECOMMIT_FAIL_CLOSED_PASS negatives=7*'') -or (($vm -join [Environment]::NewLine) -notlike ''*R264_MALFORMED_RESERVATION_REJECTED cases=5*'') -or (($vm -join [Environment]::NewLine) -notlike ''*R264_RELEASE_CYCLES_PASS cycles=32 guest_executed=0*'')) {'
        '            throw ''R264_SPARSE_VM_NATIVE_CI_FAILED'''
        '          }'
        '          Write-Output ''R264_SPARSE_VM_NATIVE_CI_PASS cases=4'''
        '      - name: R266 sparse PE raw-byte Win32 read-only differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $rawPages = @(& cargo.exe test --locked --offline --test sparse_raw_pages -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($rawPages -join [Environment]::NewLine) -notlike ''*R266_RAW_PAGE_ORACLE_PASS reserved=201326592 committed=12288 pages=3 guest_executed=0*'') -or (($rawPages -join [Environment]::NewLine) -notlike ''*R266_FILE_METADATA_NEGATIVES_PASS cases=5*'') -or (($rawPages -join [Environment]::NewLine) -notlike ''*R266_PAGE_PRECOMMIT_NEGATIVES_PASS cases=7*'') -or (($rawPages -join [Environment]::NewLine) -notlike ''*R266_PAGE_COPY_RELEASE_PASS cycles=64 guest_executed=0*'')) {'
        '            throw ''R266_NATIVE_RAW_PAGE_CI_FAILED'''
        '          }'
        '          Write-Output ''R266_NATIVE_RAW_PAGE_CI_PASS cases=4'''
        '      - name: R268 exact PE Win64 six-argument indirect IAT differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $sixArgs = @(& cargo.exe test --locked --offline --test six_arg_import -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or ($sixArgs -cnotcontains ''test r268_six_win64_arguments_survive_indirect_iat_call ... R268_SIX_ARG_IAT_NATIVE_PASS cases=10'') -or ($sixArgs -cnotcontains ''test r268_nonallowlisted_machine_and_import_mutations_are_rejected ... R268_SIX_ARG_MUTANTS_REJECTED cases=12'') -or ($sixArgs -cnotcontains ''test r268_repeat_native_wx_iat_and_unwind_lifetimes ... R268_SIX_ARG_LIFETIME_PASS iterations=32'')) {'
        '            throw ''R268_SIX_ARG_NATIVE_CI_FAILED'''
        '          }'
        '          $sixArgs | ForEach-Object { Write-Output $_ }'
        '          Write-Output ''R268_SIX_ARG_CI_PASS cases=3'''
        '      - name: R269 fixed PE owned Win64 thread IAT differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $ownedThread = @(& cargo.exe test --locked --offline --test owned_thread_import -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($ownedThread -join [Environment]::NewLine) -notlike ''*R269_GUEST_IAT_OWNED_THREAD_PASS cases=4*'') -or (($ownedThread -join [Environment]::NewLine) -notlike ''*R269_GUEST_IAT_NEGATIVES_PASS cases=15*'') -or (($ownedThread -join [Environment]::NewLine) -notlike ''*R269_GUEST_IAT_THREAD_LIFETIME_PASS iterations=32*'')) {'
        '            throw ''R269_OWNED_THREAD_IAT_CI_FAILED'''
        '          }'
        '          $ownedThread | ForEach-Object { Write-Output $_ }'
        '          Write-Output ''R269_OWNED_THREAD_IAT_NATIVE_CI_PASS cases=3'''
        '      - name: R269 native GPU failure witness differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $fault = @(& cargo.exe test --locked --offline --test r256_gpu_fence_trace r269_native_gpu_failure_cannot_hide_behind_complete_success_receipt -- --exact --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($fault -join [Environment]::NewLine) -notlike ''*R269_GPU_FAULT_WITNESS_NEGATIVES_PASS cases=10*'')) {'
        '            throw ''R269_NATIVE_GPU_FAULT_CI_FAILED'''
        '          }'
        '          $fault | ForEach-Object { Write-Output $_ }'
        '          Write-Output ''R269_NATIVE_GPU_FAULT_CI_PASS'''
        '      - name: R258 bounded WER fail-fast signature differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $wer = @(& pwsh -NoProfile -NonInteractive -File ./tests/r258-wer-crash.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '          if ($LASTEXITCODE -ne 0 -or (($wer -join "`n") -notlike ''*R258_NATIVE_WER_CONTRACT_PASS cases=9*'')) {'
        '            throw ''R258_WER_CI_DIFFERENTIAL_FAILED'''
        '          }'
        '      - name: R260 bounded x64 minidump and CLI differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $dump = @(& cargo.exe test --locked --offline --test minidump_fault -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or'
        '              (($dump -join "`n") -notlike ''*R260_MINIDUMP_SYNTHETIC_PASS cases=9 negatives=8*'') -or'
        '              (($dump -join "`n") -notlike ''*R260_MINIDUMP_CLI_ROUNDTRIP_PASS*'') -or'
        '              (($dump -join "`n") -notlike ''*R260_MINIDUMP_CLI_BAD_MAGIC_REJECTED_PASS*'')) {'
        '            throw ''R260_MINIDUMP_CI_DIFFERENTIAL_FAILED'''
        '          }'
    ) -join [Environment]::NewLine
    Assert-NativeCi $nativeFixture
    # R271: an omitted manual trigger must fail before native gate acceptance.
    $withoutDispatch = $nativeFixture.Replace('  workflow_dispatch:', '')
    $caught = $false
    try { Assert-NativeCi $withoutDispatch } catch {
        $caught = $_.Exception.Message -ceq 'R271_EXACT_MAIN_DISPATCH_REQUIRED'
    }
    if (-not $caught) { throw 'R271_MANUAL_DISPATCH_FAIL_OPEN' }
    Write-Output 'R271_MANUAL_DISPATCH_NEGATIVE_PASS cases=1'
    # R275: manual workflow success is not a PR merge-context status.
    # Both default-branch push and pull_request triggers are mandatory.
    $separator = [Environment]::NewLine
    $requiredEvents = @(
        ('  push:' + $separator + '    branches: [main]')
        ('  pull_request:' + $separator + '    branches: [main]')
    )
    foreach ($event in $requiredEvents) {
        if (-not $nativeFixture.Contains($event)) { throw 'R275_CI_EVENT_FIXTURE_DRIFT' }
        foreach ($mutation in @('', $event.Replace('[main]', '[dev]'))) {
            $mutant = $nativeFixture.Replace($event, $mutation)
            if ($mutant -ceq $nativeFixture) { throw 'R275_EVENT_MUTANT_NOT_APPLIED' }
            $caught = $false
            try { Assert-NativeCi $mutant } catch {
                $caught = $_.Exception.Message -ceq 'R275_DEFAULT_BRANCH_EVENT_REQUIRED'
            }
            if (-not $caught) { throw 'R275_EVENT_TRIGGER_FAIL_OPEN' }
        }
    }
    Write-Output 'R275_DEFAULT_BRANCH_EVENT_NEGATIVES_PASS cases=4'
    # R277: duplicated or missing root event map must never get a PASS.
    foreach ($mutant in @(
        $nativeFixture.Replace('on:', ''),
        ($nativeFixture + [Environment]::NewLine + 'on:' + [Environment]::NewLine + '  workflow_dispatch:')
    )) {
        if ($mutant -ceq $nativeFixture) { throw 'R277_ROOT_EVENT_MUTANT_NOT_APPLIED' }
        $caught = $false
        try { Assert-NativeCi $mutant } catch {
            $caught = $_.Exception.Message -ceq 'R277_ON_BLOCK_REQUIRED'
        }
        if (-not $caught) { throw 'R277_EVENT_ROOT_FAIL_OPEN' }
    }
    Write-Output 'R277_EVENT_ROOT_NEGATIVES_PASS cases=2'
    # R252 test-first: losing a mandatory R250 marker or its assertion must fail.
    $r252Mutations = @(
        '              ''R250_TWO_IMPORT_WIN64_ABI_PASS cases=6'','
        '              ''R250_CLI_PID_HOST_IAT_PASS positives=4 negatives=4'''
        '              throw (''R250_REQUIRED_MARKER_MISSING '' + $marker)'
    )
    foreach ($removed in $r252Mutations) {
        $mutant = $nativeFixture.Replace($removed, '')
        if ($removed -like '*R250_CLI_PID_HOST_IAT_PASS*') {
            # Removing the final array element must also remove the previous comma.
            $mutant = $mutant.Replace(
                "              'R250_NAMED_PID_HOST_ABI_PASS cases=6 negatives=8',",
                "              'R250_NAMED_PID_HOST_ABI_PASS cases=6 negatives=8'")
        }
        if ($mutant -ceq $nativeFixture) { throw 'R252_MUTANT_NOT_APPLIED' }
        $caught = $false
        try { Assert-NativeCi $mutant } catch {
            $caught = $_.Exception.Message -like 'R252_*'
        }
        if (-not $caught) { throw ('R252_R250_MARKER_FAIL_OPEN ' + $removed) }
    }
    $r252NoThrow = $nativeFixture.Replace(
        '              throw (''R250_REQUIRED_MARKER_MISSING '' + $marker)',
        '              Write-Output (''R250_REQUIRED_MARKER_MISSING '' + $marker)')
    $caught = $false
    try { Assert-NativeCi $r252NoThrow } catch {
        $caught = $_.Exception.Message -like 'R252_*'
    }
    if (-not $caught) { throw 'R252_NO_THROW_MARKER_CHECK_ACCEPTED' }
    Write-Output 'R252_R250_MARKER_NEGATIVES_PASS cases=4'
    foreach ($drop in @('    needs: publication-policy', '      - name: Native Rust regression tests', '      - name: Cross-format Git blob SHA-1 and SHA-256', '      - name: R228 bounded native import scan', '      - name: Native executable positive and negative', '      - name: R222 native Windows import TLS differential', '          $observed = @(& $script -RepoRoot $env:GITHUB_WORKSPACE)', '      - name: R230 native x64 machine code differential', '          $entryResults = @(& cargo.exe test --locked --offline --test native_entry -- --nocapture --test-threads=1)', '      - name: R233 fixed synthetic PE entry differential', '          $mappedResults = @(& cargo.exe test --locked --offline --test mapped_entry -- --nocapture --test-threads=1)', '      - name: R234 fixed Win64 synthetic IAT callback differential', '          $bridgeResults = @(& cargo.exe test --locked --offline --test import_bridge -- --nocapture --test-threads=1)', '      - name: R235 bounded host work budget differential', '          $budgetResults = @(& cargo.exe test --locked --offline --test work_budget -- --nocapture --test-threads=1)')) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $_.Exception.Message -like 'R211_NATIVE_CI_INCOMPLETE *' }
        if (-not $caught) { throw ('R216_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    # R287: a source-matched native CLI is not optional. Deleting each
    # required line from the actual workflow must fail closed.
    $r287Required = @(
        '      - name: R285 source-bound native metadata CLI admission'
        '          $coverage = @(& $exe coverage $exe)'
        '          $triage = @(& $exe triage $exe)'
        "          Write-Output 'R285_NATIVE_CLI_SOURCE_BOUNDARY_PASS positives=2 negatives=1'"
    )
    foreach ($requiredLine in $r287Required) {
        if (-not $nativeFixture.Contains($requiredLine)) { throw 'R287_CLI_FIXTURE_MISSING' }
        $mutant = $nativeFixture.Replace($requiredLine, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R287_NATIVE_CLI_GATE_FAIL_OPEN ' + $requiredLine) }
    }
    Write-Output 'R287_NATIVE_CLI_GATE_NEGATIVES_PASS cases=4'
    # R288: deleting the Windows mutation-test invocation or its fail gate
    # must not produce a green publication policy.
    $r288Required = @(
        '      - name: R288 fail-closed owner admission mutation negative'
        '          pwsh -NoProfile -NonInteractive -File ./tests/r288-owner-title-admission.ps1'
        '          if ($LASTEXITCODE -ne 0) { throw ''R288_OWNER_ADMISSION_MUTATION_FAILED'' }'
        "          Write-Output 'R288_OWNER_ADMISSION_MUTATION_CI_PASS'"
    )
    foreach ($requiredLine in $r288Required) {
        if (-not $nativeFixture.Contains($requiredLine)) { throw 'R288_CI_FIXTURE_MISSING' }
        $mutant = $nativeFixture.Replace($requiredLine, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $_.Exception.Message -like 'R211_NATIVE_CI_INCOMPLETE *' }
        if (-not $caught) { throw ('R288_CI_FAIL_OPEN ' + $requiredLine) }
    }
    Write-Output 'R288_OWNER_ADMISSION_CI_MUTANTS_PASS cases=4'
    # R235 - mutate the original full synthetic native job; expect rejection.
    $cargoCommands = @(
        '        run: cargo fmt --all -- --check'
        '        run: cargo clippy --workspace --all-targets --locked -- -D warnings'
        '        run: cargo test --workspace --locked -- --test-threads=1'
        '        run: cargo build --workspace --locked'
    )
    foreach ($command in $cargoCommands) {
        if (-not $nativeFixture.Contains($command)) { throw ('R235_NOOP_FIXTURE_MISSING ' + $command) }
        $mutant = $nativeFixture.Replace($command, "        run: Write-Output 'R235_NOOP'")
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R235_CARGO_NOOP_ACCEPTED ' + $command) }
    }
    Write-Output 'R235_CARGO_NOOP_MUTANTS_REJECTED cases=4'
    # R289: default-members must not silently exclude new workspace crates.
    foreach ($scoped in @(
        '        run: cargo clippy --workspace --all-targets --locked -- -D warnings'
        '        run: cargo test --workspace --locked -- --test-threads=1'
        '        run: cargo build --workspace --locked'
    )) {
        if (-not $nativeFixture.Contains($scoped)) { throw ('R289_SCOPE_FIXTURE_MISSING ' + $scoped) }
        $mutant = $nativeFixture.Replace($scoped, $scoped.Replace(' --workspace', ''))
        if ($mutant -ceq $nativeFixture) { throw 'R289_SCOPE_MUTATION_NOT_APPLIED' }
        $caught = $false
        try { Assert-NativeCi $mutant } catch {
            $caught = $_.Exception.Message -like 'R235_NATIVE_CARGO_COMMAND_MISMATCH*'
        }
        if (-not $caught) { throw 'R289_UNSCOPED_CARGO_ADMITTED' }
    }
    Write-Output 'R289_WORKSPACE_SCOPE_NEGATIVES_PASS cases=3'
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
    # R236 refuses a missing native DXGI step, missing exact invocation
    # and a command displaced into an unrelated CI step.
    $r236Command = '          $observedDxgi = @(& pwsh -NoProfile -NonInteractive -File ./tests/r236-dxgi-budget.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
    foreach ($drop in @('      - name: R236 native DXGI budget ABI selftest', $r236Command)) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R236_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    $misplaced = $nativeFixture.Replace($r236Command, '')
    $misplaced = $misplaced.Replace('      - name: Rust format', ($r236Command + "`n      - name: Rust format"))
    $caught = $false
    try { Assert-NativeCi $misplaced } catch { $caught = $true }
    if (-not $caught) { throw 'R236_MISPLACED_COMMAND_ACCEPTED' }
    Write-Output 'R236_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=3'
    # Fail closed on the R237 step or its command disappearing, being moved,
    # or being replaced by an advisory disabled command.
    $r237Command = '          $dynamicResults = @(& cargo.exe test --locked --offline --test dxgi_admission -- --nocapture --test-threads=1)'
    foreach ($drop in @('      - name: R237 changing DXGI budget admission differential', $r237Command)) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R237_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    $moved = $nativeFixture.Replace($r237Command, '')
    $moved = $moved.Replace('      - name: Rust format', ($r237Command + "`n      - name: Rust format"))
    $caught = $false
    try { Assert-NativeCi $moved } catch { $caught = $true }
    if (-not $caught) { throw 'R237_MISPLACED_NATIVE_GATE_ACCEPTED' }
    $disabled = $nativeFixture.Replace('      - name: R237 changing DXGI budget admission differential', "      - name: R237 changing DXGI budget admission differential`n        if: false")
    $caught = $false
    try { Assert-NativeCi $disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R237_SKIPPED_NATIVE_GATE_ACCEPTED' }
    Write-Output 'R237_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=4'
    # R240: original compiler + mutation controls must stay in a named,
    # enabled Windows native CI step with the exact executable invocation.
    $r240Step = '      - name: R240 native D3D12 copy fence selftest'
    $r240Cmd = '          $d3d12Results = @(& pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
    foreach ($drop in @($r240Step, $r240Cmd)) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R240_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    $moved = $nativeFixture.Replace($r240Cmd, '')
    $moved = $moved.Replace('      - name: Rust format', ($r240Cmd + [Environment]::NewLine + '      - name: Rust format'))
    $caught = $false
    try { Assert-NativeCi $moved } catch { $caught = $true }
    if (-not $caught) { throw 'R240_MISPLACED_NATIVE_GATE_ACCEPTED' }
    $skipped = $nativeFixture.Replace($r240Step, ($r240Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R240_SKIPPED_NATIVE_GATE_ACCEPTED' }
    Write-Output 'R240_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=4'
    $r259Step = '      - name: R259 native DXIL compute selftest'
    $r259Cmd = '          $computeResults = @(& pwsh -NoProfile -NonInteractive -File ./tests/r259-dxil-compute.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
    foreach ($drop in @($r259Step, $r259Cmd)) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R259_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    $disabled = $nativeFixture.Replace($r259Step, ($r259Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R259_SKIPPED_NATIVE_GATE_ACCEPTED' }
    Write-Output 'R259_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=3'
    # R271: each missing native witness, command, throw or disabled
    # workflow step must reject publication, not merely suppress a PASS.
    $r271Step = '      - name: R271 DXIL source-keyed precompile cache differential'
    $r271Missing = @(
        $r271Step
        '          $cacheResults = @(& pwsh -NoProfile -NonInteractive -File ./tests/r271-precompile-cache.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        'R271_DXIL_PRECOMPILE_HIT_MISS_PASS cases=2'
        'R271_DXIL_PRECOMPILE_NO_REWRITE_PASS'
        'R271_DXIL_PRECOMPILE_INVALIDATION_PASS cases=3'
        'R271_DXIL_PRECOMPILE_NEGATIVES_PASS cases=4'
        'R272_SOURCE_PREPROCESSOR_NEGATIVES_PASS cases=2'
        'R279_DXIL_FORGED_DIGEST_MAGIC_NEGATIVE_PASS cases=1'
        'R280_DXBC_CONTAINER_SIZE_NEGATIVE_PASS cases=1'
        'R284_DXBC_PART_BOUNDS_NEGATIVES_PASS cases=2'
        'R285_DXBC_PART_SPAN_NEGATIVES_PASS cases=2'
        'R271_OWNED_TEST_SCRATCH_CLEANED'
        '            throw ''R271_PRECOMPILE_NATIVE_CI_FAILED'''
        '          Write-Output ''R271_PRECOMPILE_NATIVE_CI_PASS'''
    )
    foreach ($missing in $r271Missing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R271_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R271_NATIVE_CI_FAIL_OPEN ' + $missing) }
    }
    $disabled271 = $nativeFixture.Replace($r271Step, ($r271Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabled271 } catch { $caught = $true }
    if (-not $caught) { throw 'R271_NATIVE_CI_DISABLED_ACCEPTED' }
    Write-Output 'R271_NATIVE_CI_NEGATIVES_PASS cases=14'
    # R250 RED: removing, relocating or disabling the SDK/Rust oracle
    # must make publication policy reject the workflow.
    $r250Step = '      - name: R250 native Win64 virtual unwind and SDK layout oracle'
    $r250Layout = '          $layout = @(& pwsh -NoProfile -NonInteractive -File ./tests/r250-win64-context-layout.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
    $r250Rust = '          $native = @(& cargo.exe test --locked --offline --test import_bridge r250_cli_reconstructs_native_prolog_body_and_epilog -- --nocapture --test-threads=1)'
    foreach ($drop in @($r250Step, $r250Layout, $r250Rust)) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R250_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    $moved = $nativeFixture.Replace($r250Layout, '')
    $moved = $moved.Replace('      - name: Rust format', ($r250Layout + [Environment]::NewLine + '      - name: Rust format'))
    $caught = $false
    try { Assert-NativeCi $moved } catch { $caught = $true }
    if (-not $caught) { throw 'R250_MISPLACED_NATIVE_GATE_ACCEPTED' }
    $skipped = $nativeFixture.Replace($r250Step, ($r250Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R250_SKIPPED_NATIVE_GATE_ACCEPTED' }
    $r250Marker = "          Write-Output 'R250_NATIVE_UNWIND_CI_PASS'"
    $withoutMarker = $nativeFixture.Replace($r250Marker, '')
    if ($withoutMarker -ceq $nativeFixture) { throw 'R250_MARKER_FIXTURE_MISSING' }
    $caught = $false
    try { Assert-NativeCi $withoutMarker } catch { $caught = $true }
    if (-not $caught) { throw 'R250_NATIVE_WITNESS_REMOVAL_ACCEPTED' }
    Write-Output 'R250_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=6'
    $r253Step = '      - name: R253 first-hop redacted import coverage differential'
    $r253Cmd = '          $firstHop = @(& cargo.exe test --locked --offline --test import_symbols r253_first_hop_coverage_is_redacted_and_never_admits_guest_execution -- --exact --nocapture --test-threads=1)'
    $r253Throw = '            throw ''R253_NATIVE_FIRST_HOP_ORACLE_FAILED'''
    foreach ($drop in @($r253Step, $r253Cmd, $r253Throw)) {
        if (-not $nativeFixture.Contains($drop)) { throw 'R253_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R253_MANDATORY_CI_CONTRACT_BYPASSED ' + $drop) }
    }
    $skipped = $nativeFixture.Replace($r253Step, ($r253Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R253_SKIPPED_CI_STEP_ACCEPTED' }
    Write-Output 'R253_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=4'
    # R255 first-uncovered coordinate evidence must be a distinct enabled CI gate.
    $r255CoordinateStep = '      - name: R255 first-uncovered import-coordinate differential'
    $r255CoordinateCmd = '          $uncovered = @(& cargo.exe test --locked --offline --test import_symbols r255_first_non_candidate_location_is_redacted_and_never_admits_guest_code -- --exact --nocapture --test-threads=1)'
    $r255CoordinateThrow = '            throw ''R255_NATIVE_FIRST_DIFFERENCE_FAILED'''
    foreach ($drop in @($r255CoordinateStep, $r255CoordinateCmd, $r255CoordinateThrow)) {
        if (-not $nativeFixture.Contains($drop)) { throw 'R255_COORDINATE_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R255_COORDINATE_CI_BYPASS ' + $drop) }
    }
    $skip = $nativeFixture.Replace($r255CoordinateStep, ($r255CoordinateStep + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $skip } catch { $caught = $true }
    if (-not $caught) { throw 'R255_COORDINATE_DISABLED_CI_ACCEPTED' }
    $noMarker = $nativeFixture.Replace("          Write-Output 'R255_FIRST_UNCOVERED_NATIVE_CI_PASS'", '')
    $caught = $false
    try { Assert-NativeCi $noMarker } catch { $caught = $true }
    if (-not $caught) { throw 'R255_COORDINATE_MISSING_MARKER_ACCEPTED' }
    Write-Output 'R255_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=5'
    # R255 test-first fail-open: the real contract test command and five
    # negative/positive witnesses must be required in native Windows CI.
    $r255Step = '      - name: R255 source-bound import contract audit differential'
    $r255Cmd = '          $audit = @(& cargo.exe test --locked --offline --test import_contracts -- --nocapture --test-threads=1)'
    $r255Marker = '              ''R253_CONTRACT_FIRST_GAP_CLI_PASS'','
    $r255Throw = '              throw (''R255_IMPORT_CONTRACT_WITNESS_MISSING '' + $marker)'
    foreach ($removed in @($r255Step, $r255Cmd, $r255Marker, $r255Throw)) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R255_MUTANT_NOT_APPLIED' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R255_CONTRACT_CI_FAIL_OPEN ' + $removed) }
    }
    $r255Skipped = $nativeFixture.Replace(
        $r255Step, ($r255Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $r255Skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R255_DISABLED_CONTRACT_STEP_ACCEPTED' }
    Write-Output 'R255_CONTRACT_CI_NEGATIVES_PASS cases=5'
    # R256 GREEN: removal of any one typed API-set witness, or its
    # native success marker, must be rejected by the real AST gate.
    $r256Witnesses = @(
        "              'R256_APISET_BOOST_FIRST_IMPORT_PASS',"
        "              'R256_APISET_CASE_VERSION_DIFFERENTIAL_PASS',"
        "              'R256_ALL_KNOWN_APISET_STILL_NO_BOOT_PASS',"
        "              'R256_APISET_ORDINAL_NO_INFERRED_NAME_PASS',"
        "              'R256_APISET_LATE_INVALID_NO_PARTIAL_REPORT_PASS'"
        "          Write-Output 'R256_APISET_TYPED_CONTRACT_CI_PASS cases=5'"
    )
    foreach ($removed in $r256Witnesses) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R256_MUTANT_NOT_APPLIED' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R256_APISET_CI_FAIL_OPEN ' + $removed) }
    }
    Write-Output 'R256_APISET_CI_NEGATIVES_PASS cases=6'
    # R257: source-bound real Win64 contract markers must survive in their native step.
    $r257Witnesses = @(
        "              'R257_APISET_PID_TID_SHARED_FIRST_HOP_PASS',"
        "              'R257_APISET_PID_TID_NEGATIVES_PASS'"
        "          Write-Output 'R257_APISET_PID_TID_CI_PASS cases=2'"
    )
    foreach ($removed in $r257Witnesses) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R257_CI_FIXTURE_NOT_APPLIED' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R257_APISET_CI_FAIL_OPEN ' + $removed) }
    }
    Write-Output 'R257_APISET_CI_NEGATIVES_PASS cases=3'
    # R257 RED controls: command loss, marker loss, throw loss and disabled step.
    $r257Step = '      - name: R257 read-only external runtime observer selftest'
    $r257Cmd = '          $probe = @(& pwsh -NoProfile -NonInteractive -File ./tests/r257-victory-live.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
    $r257Marker = 'R257_NATIVE_OBSERVER_CONTRACT_PASS cases=5'
    $r257Throw = '            throw ''R257_OBSERVER_CI_SELFTEST_FAILED'''
    foreach ($drop in @($r257Step, $r257Cmd, $r257Marker, $r257Throw)) {
        if (-not $nativeFixture.Contains($drop)) { throw 'R257_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R257_NATIVE_CI_FAIL_OPEN ' + $drop) }
    }
    $skipped = $nativeFixture.Replace($r257Step,
        ($r257Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R257_DISABLED_NATIVE_OBSERVER_STEP_ACCEPTED' }
    Write-Output 'R257_NATIVE_CI_NEGATIVES_PASS cases=5'
    # R258 GREEN: removing or disabling the native WER witness must
    # fail the same parser/AST gate used on the checked-in workflow.
    $r258Step = '      - name: R258 bounded WER fail-fast signature differential'
    $r258Command = '          $wer = @(& pwsh -NoProfile -NonInteractive -File ./tests/r258-wer-crash.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
    $r258Marker = 'R258_NATIVE_WER_CONTRACT_PASS cases=9'
    $r258Throw = '            throw ''R258_WER_CI_DIFFERENTIAL_FAILED'''
    foreach ($removed in @($r258Step, $r258Command, $r258Marker, $r258Throw)) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R258_NATIVE_WER_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R258_WER_NATIVE_CI_FAIL_OPEN ' + $removed) }
    }
    $r258Skipped = $nativeFixture.Replace($r258Step,
        ($r258Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $r258Skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R258_WER_DISABLED_CI_ACCEPTED' }
    Write-Output 'R258_WER_NATIVE_CI_NEGATIVES_PASS cases=5'
    # R259: removing either native Win64 call witness, the required throw
    # or the step-local successful assertion must be caught by the AST gate.
    $r259Mutants = @(
        "              'R259_APISET_NATIVE_TWO_IMPORT_PASS',"
        "              'R259_APISET_NEGATIVE_PASS mutants=7 oversized=1',"
        "              'R259_APISET_LIFETIMES_PASS serial=256 parallel=256'"
        '              throw (''R259_REQUIRED_MARKER_MISSING '' + $marker)'
        "          Write-Output 'R259_APISET_NATIVE_CI_PASS cases=3'"
    )
    foreach ($removed in $r259Mutants) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R259_MUTANT_NOT_APPLIED' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R259_NATIVE_CI_FAIL_OPEN ' + $removed) }
    }
    Write-Output 'R259_NATIVE_CI_NEGATIVES_PASS cases=5'

    # R261: mutation controls must reject name, command, throw, witnesses and skip.
    $r261Step = '      - name: R261 bounded live DXGI telemetry differential'
    $r261Command = '          $live = @(& cargo.exe test --locked --offline --test r256_gpu_fence_trace r261_ -- --nocapture --test-threads=1)'
    $r261Throw = '            throw ''R261_GPU_LIVE_CI_FAILED'''
    $r261Guard = 'R261_LIVE_DXGI_FIELDS_REJECTED cases=4'
    $r261OverBudget = 'R261_LIVE_OVERBUDGET_ALLOWED cases=1'
    foreach ($removed in @($r261Step, $r261Command, $r261Throw, $r261Guard, $r261OverBudget)) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R261_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R261_NATIVE_CI_FAIL_OPEN ' + $removed) }
    }
    $disabled = $nativeFixture.Replace($r261Step,
        ($r261Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R261_NATIVE_DISABLED_STEP_ACCEPTED' }
    Write-Output 'R261_NATIVE_CI_NEGATIVES_PASS cases=6'
    # R264: required command, markers, throw and enabled status must fail closed.
    $r264Step = '      - name: R264 public API-set loader first-gap differential'
    $r264Cmd = '          $apiSetProbe = @(& cargo.exe test --locked --offline --test import_contracts r264_ -- --nocapture --test-threads=1)'
    $r264Throw = '            throw ''R264_APISET_NATIVE_CI_FAILED'''
    $r264Single = 'R264_SINGLE_SCAN_FIRST_GAP_PASS'
    $r264Version2 = 'R264_APISET_LOADER_NAME_ONLY_PASS'
    $r264Version0 = 'R264_V110_PUBLIC_APISET_LOADER_PASS'
    $r264Negative = 'R264_APISET_CASE_MODULE_ORDINAL_NEGATIVES_PASS cases=4'
    $r264Malformed = 'R264_CORRUPT_IAT_NO_PARTIAL_OBSERVATION_PASS'
    $r264Success = "          Write-Output 'R264_APISET_NATIVE_CI_PASS'"
    foreach ($removed in @($r264Step, $r264Cmd, $r264Throw, $r264Single,
        $r264Version2, $r264Version0, $r264Negative, $r264Malformed, $r264Success)) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R264_NATIVE_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R264_NATIVE_CI_FAIL_OPEN ' + $removed) }
    }
    $r264Disabled = $nativeFixture.Replace($r264Step,
        ($r264Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $r264Disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R264_NATIVE_CI_DISABLED_STEP_ACCEPTED' }
    Write-Output 'R264_NATIVE_CI_NEGATIVES_PASS cases=10'
    # R263: fail-closed mutants of the real named Windows source gate.
    $r263Step = '      - name: R263 bounded first-gap host export name differential'
    $r263Cmd = '          $hostProbe = @(& cargo.exe test --locked --offline --test import_contracts r26 -- --nocapture --test-threads=1)'
    $r263Throw = '            throw ''R263_HOST_NAME_CI_FAILED'''
    $r263Positive = 'R263_PUBLIC_HOST_NAME_ONLY_PASS'
    $r263Negatives = 'R263_WRONG_CASE_MODULE_ORDINAL_REJECTED cases=3'
    $r263Malformed = 'R263_LATE_CORRUPT_IAT_NO_RECEIPT_PASS'
    $r263Success = "          Write-Output 'R263_FIRST_GAP_HOST_NAME_CI_PASS'"
    foreach ($removed in @($r263Step, $r263Cmd, $r263Throw, $r263Positive,
        $r263Negatives, $r263Malformed, $r263Success)) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R263_NATIVE_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R263_NATIVE_CI_FAIL_OPEN ' + $removed) }
    }
    $r263Disabled = $nativeFixture.Replace($r263Step,
        ($r263Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $r263Disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R263_NATIVE_CI_DISABLED_ACCEPTED' }
    Write-Output 'R263_NATIVE_CI_NEGATIVES_PASS cases=8'
    # R264: the same required R263/R264 step must verify the one-pass
    # count and late-invalid IAT negative; omission is not a green test.
    foreach ($witness in @('R264_SINGLE_VALIDATED_IMPORT_PASS',
        'R264_LATE_INVALID_IAT_NO_ADVISORY_PASS')) {
        if (-not $nativeFixture.Contains($witness)) { throw 'R264_NATIVE_FIXTURE_DRIFT' }
        $missing = $nativeFixture.Replace($witness, '')
        $caught = $false
        try { Assert-NativeCi $missing } catch { $caught = $true }
        if (-not $caught) { throw ('R264_NATIVE_CI_FAIL_OPEN ' + $witness) }
    }
    Write-Output 'R264_NATIVE_CI_NEGATIVES_PASS cases=2'
    # R260: fail closed if the native test, exception witness, CLI witness,
    # rejection witness or throw disappears, or the whole step is disabled.
    $r260Step = '      - name: R260 bounded x64 minidump and CLI differential'
    $r260Cmd = '          $dump = @(& cargo.exe test --locked --offline --test minidump_fault -- --nocapture --test-threads=1)'
    $r260Mark = 'R260_MINIDUMP_SYNTHETIC_PASS cases=9 negatives=8'
    $r260Cli = 'R260_MINIDUMP_CLI_ROUNDTRIP_PASS'
    $r260Reject = 'R260_MINIDUMP_CLI_BAD_MAGIC_REJECTED_PASS'
    $r260Throw = '            throw ''R260_MINIDUMP_CI_DIFFERENTIAL_FAILED'''
    foreach ($removed in @($r260Step, $r260Cmd, $r260Mark, $r260Cli, $r260Reject, $r260Throw)) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R260_MINIDUMP_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R260_MINIDUMP_CI_FAIL_OPEN ' + $removed) }
    }
    $r260Skipped = $nativeFixture.Replace($r260Step,
        ($r260Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $r260Skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R260_MINIDUMP_DISABLED_CI_ACCEPTED' }
    Write-Output 'R260_MINIDUMP_NATIVE_CI_NEGATIVES_PASS cases=7'
    # R262 native test step cannot be omitted, disabled, or reduced to an
    # advisory "PASS" without executing both the positive and negative paths.
    $r262Step = '      - name: R262 sparse PE image header-only native differential'
    $r262Missing = @(
        $r262Step
        '          $sparse = @(& cargo.exe test --locked --offline --test sparse_layout -- --nocapture --test-threads=1)'
        '            throw ''R262_SPARSE_NATIVE_CI_FAILED'''
        'R262_LARGE_LAYOUT_CLI_PASS'
        'R262_SPARSE_NEGATIVES_PASS cases=7'
        'R262_HEADER_ONLY_PLAN_PASS file_virtual=1073741824 header_read_limit=2048'
        'R262_REORDERED_NONOVERLAP_PASS'
        '          Write-Output ''R262_SPARSE_NATIVE_CI_PASS cases=4'''
    )
    foreach ($missing in $r262Missing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R262_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R262_SPARSE_CI_FAIL_OPEN ' + $missing) }
    }
    $disabled = $nativeFixture.Replace(
        $r262Step,
        ($r262Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R262_SPARSE_DISABLED_STEP_ACCEPTED' }
    Write-Output 'R262_SPARSE_NATIVE_CI_NEGATIVES_PASS cases=9'
    # R264: require one real, enabled native VM test and four exact witnesses.
    $r264Step = '      - name: R264 Windows sparse virtual memory ownership differential'
    $r264Missing = @(
        $r264Step
        '          $vm = @(& cargo.exe test --locked --offline --test sparse_vm -- --nocapture --test-threads=1)'
        '            throw ''R264_SPARSE_VM_NATIVE_CI_FAILED'''
        'R264_VIRTUAL_RESERVE_SELECTIVE_COMMIT_PASS reserved=201326592 committed=8192'
        'R264_PRECOMMIT_FAIL_CLOSED_PASS negatives=7'
        'R264_MALFORMED_RESERVATION_REJECTED cases=5'
        'R264_RELEASE_CYCLES_PASS cycles=32 guest_executed=0'
        '          Write-Output ''R264_SPARSE_VM_NATIVE_CI_PASS cases=4'''
    )
    foreach ($missing in $r264Missing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R264_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R264_NATIVE_CI_FAIL_OPEN ' + $missing) }
    }
    $disabled = $nativeFixture.Replace(
        $r264Step,
        ($r264Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R264_NATIVE_CI_DISABLED_ACCEPTED' }
    Write-Output 'R264_NATIVE_CI_NEGATIVES_PASS cases=9'
    # R266: intentionally corrupt each required native witness or CI control.
    $r266Step = '      - name: R266 sparse PE raw-byte Win32 read-only differential'
    $r266Missing = @(
        $r266Step
        '          $rawPages = @(& cargo.exe test --locked --offline --test sparse_raw_pages -- --nocapture --test-threads=1)'
        '            throw ''R266_NATIVE_RAW_PAGE_CI_FAILED'''
        'R266_RAW_PAGE_ORACLE_PASS reserved=201326592 committed=12288 pages=3 guest_executed=0'
        'R266_FILE_METADATA_NEGATIVES_PASS cases=5'
        'R266_PAGE_PRECOMMIT_NEGATIVES_PASS cases=7'
        'R266_PAGE_COPY_RELEASE_PASS cycles=64 guest_executed=0'
        '          Write-Output ''R266_NATIVE_RAW_PAGE_CI_PASS cases=4'''
    )
    foreach ($missing in $r266Missing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R266_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R266_NATIVE_CI_FAIL_OPEN ' + $missing) }
    }
    $disabledR266 = $nativeFixture.Replace(
        $r266Step,
        ($r266Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabledR266 } catch { $caught = $true }
    if (-not $caught) { throw 'R266_NATIVE_CI_DISABLED_ACCEPTED' }
    Write-Output 'R266_NATIVE_CI_NEGATIVES_PASS cases=9'
    # R268: mutation check includes direct native command, three independent
    # evidence markers, guard throw, success receipt and disabled-step bypass.
    $r268Step = '      - name: R268 exact PE Win64 six-argument indirect IAT differential'
    $r268Missing = @(
        $r268Step
        '          $sixArgs = @(& cargo.exe test --locked --offline --test six_arg_import -- --nocapture --test-threads=1)'
        'R268_SIX_ARG_IAT_NATIVE_PASS cases=10'
        'R268_SIX_ARG_MUTANTS_REJECTED cases=12'
        'R268_SIX_ARG_LIFETIME_PASS iterations=32'
        '            throw ''R268_SIX_ARG_NATIVE_CI_FAILED'''
        '          Write-Output ''R268_SIX_ARG_CI_PASS cases=3'''
    )
    foreach ($missing in $r268Missing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R268_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R268_NATIVE_CI_FAIL_OPEN ' + $missing) }
    }
    $disabledR268 = $nativeFixture.Replace(
        $r268Step,
        ($r268Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabledR268 } catch { $caught = $true }
    if (-not $caught) { throw 'R268_NATIVE_CI_DISABLED_ACCEPTED' }
    Write-Output 'R268_NATIVE_CI_NEGATIVES_PASS cases=8'
    # R269: a green test must not pass from a broader wildcard or
    # from a different count sharing the original numeric prefix.
    $exactR268Witness = '($sixArgs -cnotcontains ''test r268_six_win64_arguments_survive_indirect_iat_call ... R268_SIX_ARG_IAT_NATIVE_PASS cases=10'')'
    if (-not $nativeFixture.Contains($exactR268Witness)) { throw 'R269_EXACT_FIXTURE_DRIFT' }
    foreach ($weakened in @(
        '($sixArgs -cnotcontains ''test r268_six_win64_arguments_survive_indirect_iat_call ... R268_SIX_ARG_IAT_NATIVE_PASS cases=100'')',
        '(($sixArgs -join [Environment]::NewLine) -notlike ''*R268_SIX_ARG_IAT_NATIVE_PASS cases=10*'')'
    )) {
        $mutant = $nativeFixture.Replace($exactR268Witness, $weakened)
        $caught = $false
        try { Assert-NativeCi $mutant } catch {
            $caught = $_.Exception.Message -like 'R269_NATIVE_CI_EXACT_WITNESS_MISSING *'
        }
        if (-not $caught) { throw 'R269_EXACT_WITNESS_FAIL_OPEN' }
    }
    Write-Output 'R269_EXACT_WITNESS_NEGATIVES_PASS cases=2'
    # R269: exact command, three outcome markers, exit guard and disabled
    # step are all tested as independent contract-breaking mutations.
    $r269Step = '      - name: R269 fixed PE owned Win64 thread IAT differential'
    $r269Missing = @(
        $r269Step
        '          $ownedThread = @(& cargo.exe test --locked --offline --test owned_thread_import -- --nocapture --test-threads=1)'
        'R269_GUEST_IAT_OWNED_THREAD_PASS cases=4'
        'R269_GUEST_IAT_NEGATIVES_PASS cases=15'
        'R269_GUEST_IAT_THREAD_LIFETIME_PASS iterations=32'
        '            throw ''R269_OWNED_THREAD_IAT_CI_FAILED'''
        '          Write-Output ''R269_OWNED_THREAD_IAT_NATIVE_CI_PASS cases=3'''
    )
    foreach ($missing in $r269Missing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R269_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R269_NATIVE_CI_FAIL_OPEN ' + $missing) }
    }
    $disabledR269 = $nativeFixture.Replace(
        $r269Step,
        ($r269Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabledR269 } catch { $caught = $true }
    if (-not $caught) { throw 'R269_NATIVE_CI_DISABLED_ACCEPTED' }
    Write-Output 'R269_NATIVE_CI_NEGATIVES_PASS cases=8'
    # R269: native fault marker cannot become a PASS through a disabled step,
    # missing command, absent witness or removed top-level throw.
    $r269GpuStep = '      - name: R269 native GPU failure witness differential'
    $r269GpuMissing = @(
        $r269GpuStep
        '          $fault = @(& cargo.exe test --locked --offline --test r256_gpu_fence_trace r269_native_gpu_failure_cannot_hide_behind_complete_success_receipt -- --exact --nocapture --test-threads=1)'
        'R269_GPU_FAULT_WITNESS_NEGATIVES_PASS cases=10'
        '            throw ''R269_NATIVE_GPU_FAULT_CI_FAILED'''
        '          Write-Output ''R269_NATIVE_GPU_FAULT_CI_PASS'''
    )
    foreach ($missing in $r269GpuMissing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R269_GPU_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R269_NATIVE_GPU_FAULT_CI_FAIL_OPEN ' + $missing) }
    }
    $r269GpuDisabled = $nativeFixture.Replace(
        $r269GpuStep,
        ($r269GpuStep + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $r269GpuDisabled } catch { $caught = $true }
    if (-not $caught) { throw 'R269_NATIVE_GPU_FAULT_CI_DISABLED_ACCEPTED' }
    Write-Output 'R269_NATIVE_GPU_FAULT_CI_NEGATIVES_PASS cases=6'
    # R242 test-first: static native CI gates must reject PowerShell early success
    # even when the required command remains as source text in its named step.
    $r242Transfers = @(
        @{ Name = 'before-exit'; Statement = '          exit 0'; After = $false }
        @{ Name = 'nested-if'; Statement = '          if ($true) { exit 0 }'; After = $false }
        @{ Name = 'semicolon-exit'; Statement = '          $null = 1; exit 0'; After = $false }
        @{ Name = 'before-return'; Statement = '          return'; After = $false }
        @{ Name = 'nested-return'; Statement = '          if ($true) { return }'; After = $false }
        @{ Name = 'after-command'; Statement = '          exit 0'; After = $true }
        @{ Name = 'masked-if'; Statement = '          if ($LASTEXITCODE -ne 0) { exit 0 }'; After = $true }
    )
    $r242Rejected = 0
    foreach ($case in $r242Transfers) {
        $replacement = if ($case.After) { $r236Command + [Environment]::NewLine + $case.Statement } else { $case.Statement + [Environment]::NewLine + $r236Command }
        $mutant = $nativeFixture.Replace($r236Command, $replacement)
        if ($mutant -ceq $nativeFixture) { throw 'R242_NATIVE_FIXTURE_NOT_MUTATED' }
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $_.Exception.Message -like 'R242_NATIVE_SCRIPT_EARLY_SUCCESS *' }
        if (-not $caught) { throw ('R242_NATIVE_CONTROL_TRANSFER_ACCEPTED case=' + $case.Name) }
        $r242Rejected++
    }
    # Source strings containing exit/return are not PowerShell control transfers.
    $r242Safe = $nativeFixture.Replace($r236Command, ('          Write-Output ''literal exit 0 and return''' + [Environment]::NewLine + $r236Command))
    Assert-NativeCi $r242Safe
    Write-Output ('R242_NATIVE_AST_CONTROL_TRANSFER_REJECTED cases=' + $r242Rejected + ' literal_control=1')
    # R244 RED: a required command must be a top-level executable assignment.
    # Raw text and a parsed script without exit/return do not establish reachability.
    $r244Mutants = @(
        @{ Name = 'false-branch'; Code = ('          if ($false) {' + [Environment]::NewLine + $r236Command + [Environment]::NewLine + '          }') }
        @{ Name = 'inert-here-string'; Code = ("          `$unused = @'" + [Environment]::NewLine + $r236Command + [Environment]::NewLine + "          '@") }
        @{ Name = 'unused-function'; Code = ('          function NeverCalled {' + [Environment]::NewLine + $r236Command + [Environment]::NewLine + '          }') }
    )
    $r244Rejected = 0
    foreach ($case in $r244Mutants) {
        $mutant = $nativeFixture.Replace($r236Command, $case.Code)
        if ($mutant -ceq $nativeFixture) { throw 'R244_MUTANT_NOT_APPLIED' }
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $_.Exception.Message -like 'R244_NATIVE_REQUIRED_COMMAND_NOT_TOPLEVEL *' }
        if (-not $caught) { throw ('R244_NATIVE_UNREACHABLE_COMMAND_ACCEPTED case=' + $case.Name) }
        $r244Rejected++
    }
    # Control: the original fixture must retain a real top-level invocation.
    Assert-NativeCi $nativeFixture
    Write-Output ('R244_NATIVE_TOPLEVEL_COMMAND_REJECTED cases=' + $r244Rejected + ' positive=1')
    # Both controls must be rejected by Assert-NativeCi, not merely mentioned.
    $r244Marker = "              'R244_FAIL_CLOSED_DIFFERENTIAL_PASS negatives=4 positive=1',"
    $without = $nativeFixture.Replace($r244Marker, '')
    if ($without -ceq $nativeFixture) { throw 'R244_FIXTURE_MARKER_MISSING' }
    $caught = $false
    try { Assert-NativeCi $without } catch { $caught = $true }
    if (-not $caught) { throw 'R244_REMOVED_MARKER_ACCEPTED' }
    $moved = $without.Replace('      - name: Rust format',
                              ($r244Marker + [Environment]::NewLine + '      - name: Rust format'))
    $caught = $false
    try { Assert-NativeCi $moved } catch { $caught = $true }
    if (-not $caught) { throw 'R244_CROSS_STEP_MARKER_ACCEPTED' }
    Write-Output 'R244_NATIVE_CI_MARKER_NEGATIVES_PASS cases=2'
    # R246 test-first: the required native command must not be skipped by an
    # implicit loop control transfer which can exit pwsh successfully.
    $r246Cases = @(
        @{ Name = 'before-break'; Statement = '          break'; After = $false }
        @{ Name = 'before-continue'; Statement = '          continue'; After = $false }
        @{ Name = 'nested-break'; Statement = '          if ($true) { break }'; After = $false }
        @{ Name = 'nested-continue'; Statement = '          if ($true) { continue }'; After = $false }
        @{ Name = 'after-break'; Statement = '          break'; After = $true }
        @{ Name = 'after-continue'; Statement = '          continue'; After = $true }
    )
    $r246Rejected = 0
    foreach ($case in $r246Cases) {
        $replacement = if ($case.After) {
            $r236Command + [Environment]::NewLine + $case.Statement
        } else {
            $case.Statement + [Environment]::NewLine + $r236Command
        }
        $mutant = $nativeFixture.Replace($r236Command, $replacement)
        if ($mutant -ceq $nativeFixture) { throw 'R246_NATIVE_FIXTURE_NOT_MUTATED' }
        $caught = $false
        try { Assert-NativeCi $mutant } catch {
            $caught = $_.Exception.Message -like 'R246_NATIVE_SCRIPT_EARLY_TRANSFER *'
        }
        if (-not $caught) { throw ('R246_NATIVE_CONTROL_TRANSFER_ACCEPTED case=' + $case.Name) }
        $r246Rejected++
    }
    $r246Safe = $nativeFixture.Replace($r236Command, (
        '          Write-Output ''literal break continue''' + [Environment]::NewLine + $r236Command))
    Assert-NativeCi $r246Safe
    Write-Output ('R246_NATIVE_BREAK_CONTINUE_REJECTED cases=' + $r246Rejected + ' literal_control=1')
    Write-Output 'R235_CI_BINDING_NEGATIVES_PASS cases=15'
    Write-Output 'R230_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=9'
    Write-Output 'R233_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=11'
    Write-Output 'R234_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=13'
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

        '(?m)^          Write-Output ''R297_GPU_REPLAY_CI_PASS''
        '(?m)^          \$probe = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r257-victory-live\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$'
        '(?m)^      - name: R264 public API-set loader first-gap differential$'
        '(?m)^          \$apiSetProbe = @\(& cargo\.exe test --locked --offline --test import_contracts r264_ -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R263 bounded first-gap host export name differential$'
        '(?m)^          \$hostProbe = @\(& cargo\.exe test --locked --offline --test import_contracts r26 -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R261 bounded live DXGI telemetry differential$'
        '(?m)^          \$live = @\(& cargo\.exe test --locked --offline --test r256_gpu_fence_trace r261_ -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R262 sparse PE image header-only native differential$'
        '(?m)^          \$sparse = @\(& cargo\.exe test --locked --offline --test sparse_layout -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R264 Windows sparse virtual memory ownership differential$'
        '(?m)^          \$vm = @\(& cargo\.exe test --locked --offline --test sparse_vm -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R266 sparse PE raw-byte Win32 read-only differential$'
        '(?m)^          \$rawPages = @\(& cargo\.exe test --locked --offline --test sparse_raw_pages -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R268 exact PE Win64 six-argument indirect IAT differential$'
        '(?m)^          \$sixArgs = @\(& cargo\.exe test --locked --offline --test six_arg_import -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R269 fixed PE owned Win64 thread IAT differential$'
        '(?m)^          \$ownedThread = @\(& cargo\.exe test --locked --offline --test owned_thread_import -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R269 native GPU failure witness differential$'
        '(?m)^          \$fault = @\(& cargo\.exe test --locked --offline --test r256_gpu_fence_trace r269_native_gpu_failure_cannot_hide_behind_complete_success_receipt -- --exact --nocapture --test-threads=1\)$'
        '(?m)^      - name: R258 bounded WER fail-fast signature differential$'
        '(?m)^      - name: R260 bounded x64 minidump and CLI differential$'
        '(?m)^          \$wer = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r258-wer-crash\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$'
        '(?m)^      - name: R255 source-bound import contract audit differential$'
        '(?m)^          \$audit = @\(& cargo\.exe test --locked --offline --test import_contracts -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R255 first-uncovered import-coordinate differential$'
        '(?m)^          \$uncovered = @\(& cargo\.exe test --locked --offline --test import_symbols r255_first_non_candidate_location_is_redacted_and_never_admits_guest_code -- --exact --nocapture --test-threads=1\)$'
        '(?m)^      - name: R253 first-hop redacted import coverage differential$'
        '(?m)^          \$firstHop = @\(& cargo\.exe test --locked --offline --test import_symbols r253_first_hop_coverage_is_redacted_and_never_admits_guest_execution -- --exact --nocapture --test-threads=1\)$'
        '(?m)^      - name: R250 native Win64 virtual unwind and SDK layout oracle$',
        '(?m)^          \$layout = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r250-win64-context-layout\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$',
        '(?m)^          \$native = @\(& cargo\.exe test --locked --offline --test import_bridge r250_cli_reconstructs_native_prolog_body_and_epilog -- --nocapture --test-threads=1\)$',
        '(?m)^  windows-native:$',
        '(?m)^    needs: publication-policy$'
        '(?m)^    runs-on: windows-2022$'
        '(?m)^      - name: Exact native source identity$'
        '(?m)^      - name: Rust format$'
        '(?m)^      - name: Strict Rust Clippy$'
        '(?m)^      - name: Native Rust regression tests$'
        '(?m)^      - name: Cross-format Git blob SHA-1 and SHA-256$'
        '(?m)^      - name: Native executable build$'
        '(?m)^      - name: R285 source-bound native metadata CLI admission$'
        '(?m)^          \$coverage = @\(& \$exe coverage \$exe\)$'
        '(?m)^          \$triage = @\(& \$exe triage \$exe\)$'
        '(?m)^          Write-Output ''R285_NATIVE_CLI_SOURCE_BOUNDARY_PASS positives=2 negatives=1''$'
        '(?m)^      - name: R288 fail-closed owner admission mutation negative$'
        '(?m)^          pwsh -NoProfile -NonInteractive -File \./tests/r288-owner-title-admission\.ps1$'
        '(?m)^          if \(\$LASTEXITCODE -ne 0\) \{ throw ''R288_OWNER_ADMISSION_MUTATION_FAILED'' \}$'
        '(?m)^          Write-Output ''R288_OWNER_ADMISSION_MUTATION_CI_PASS''$'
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
        '(?m)^          \$budgetResults = @\(& cargo\.exe test --locked --offline --test work_budget -- --nocapture --test-threads=1\)$',
        '(?m)^      - name: R236 native DXGI budget ABI selftest$',
        '(?m)^          \$observedDxgi = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r236-dxgi-budget\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$',
        '(?m)^      - name: R237 changing DXGI budget admission differential$',
        '(?m)^          \$dynamicResults = @\(& cargo\.exe test --locked --offline --test dxgi_admission -- --nocapture --test-threads=1\)$',
        '(?m)^      - name: R240 native D3D12 copy fence selftest$',
        '(?m)^          \$d3d12Results = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r240-d3d12-lifetime\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$',
        '(?m)^      - name: R271 DXIL source-keyed precompile cache differential$',
        '(?m)^          \$cacheResults = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r271-precompile-cache\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$',
        '(?m)^      - name: R259 native DXIL compute selftest$',
        '(?m)^          \$computeResults = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r259-dxil-compute\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$'
    )
    foreach ($pattern in $required) {
        if ($nativeJob.Value -cnotmatch $pattern) { throw ('R211_NATIVE_CI_INCOMPLETE ' + $pattern) }
    }
    # The four cargo gates must run the exact commands, not an inert step name.
    foreach ($gate in @(
        @{ Name = 'Rust format'; Run = 'cargo fmt --all -- --check' }
        @{ Name = 'Strict Rust Clippy'; Run = 'cargo clippy --workspace --all-targets --locked -- -D warnings' }
        @{ Name = 'Native Rust regression tests'; Run = 'cargo test --workspace --locked -- --test-threads=1' }
        @{ Name = 'Native executable build'; Run = 'cargo build --workspace --locked' }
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
        @{ Name = 'R236 native DXGI budget ABI selftest'; Run = '          $observedDxgi = @(& pwsh -NoProfile -NonInteractive -File ./tests/r236-dxgi-budget.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R237 changing DXGI budget admission differential'; Run = '          $dynamicResults = @(& cargo.exe test --locked --offline --test dxgi_admission -- --nocapture --test-threads=1)' }
        @{ Name = 'R240 native D3D12 copy fence selftest'; Run = '          $d3d12Results = @(& pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R271 DXIL source-keyed precompile cache differential'; Run = '          $cacheResults = @(& pwsh -NoProfile -NonInteractive -File ./tests/r271-precompile-cache.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R259 native DXIL compute selftest'; Run = '          $computeResults = @(& pwsh -NoProfile -NonInteractive -File ./tests/r259-dxil-compute.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R250 native Win64 virtual unwind and SDK layout oracle'; Run = '          $layout = @(& pwsh -NoProfile -NonInteractive -File ./tests/r250-win64-context-layout.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R250 native Win64 virtual unwind and SDK layout oracle'; Run = '          $native = @(& cargo.exe test --locked --offline --test import_bridge r250_cli_reconstructs_native_prolog_body_and_epilog -- --nocapture --test-threads=1)' }
        @{ Name = 'R253 first-hop redacted import coverage differential'; Run = '          $firstHop = @(& cargo.exe test --locked --offline --test import_symbols r253_first_hop_coverage_is_redacted_and_never_admits_guest_execution -- --exact --nocapture --test-threads=1)' }
        @{ Name = 'R255 first-uncovered import-coordinate differential'; Run = '          $uncovered = @(& cargo.exe test --locked --offline --test import_symbols r255_first_non_candidate_location_is_redacted_and_never_admits_guest_code -- --exact --nocapture --test-threads=1)' }
        @{ Name = 'R255 source-bound import contract audit differential'; Run = '          $audit = @(& cargo.exe test --locked --offline --test import_contracts -- --nocapture --test-threads=1)' }
        @{ Name = 'R257 read-only external runtime observer selftest'; Run = '          $probe = @(& pwsh -NoProfile -NonInteractive -File ./tests/r257-victory-live.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R264 public API-set loader first-gap differential'; Run = '          $apiSetProbe = @(& cargo.exe test --locked --offline --test import_contracts r264_ -- --nocapture --test-threads=1)' }
        @{ Name = 'R263 bounded first-gap host export name differential'; Run = '          $hostProbe = @(& cargo.exe test --locked --offline --test import_contracts r26 -- --nocapture --test-threads=1)' }
        @{ Name = 'R261 bounded live DXGI telemetry differential'; Run = '          $live = @(& cargo.exe test --locked --offline --test r256_gpu_fence_trace r261_ -- --nocapture --test-threads=1)' }
        @{ Name = 'R262 sparse PE image header-only native differential'; Run = '          $sparse = @(& cargo.exe test --locked --offline --test sparse_layout -- --nocapture --test-threads=1)' }
        @{ Name = 'R264 Windows sparse virtual memory ownership differential'; Run = '          $vm = @(& cargo.exe test --locked --offline --test sparse_vm -- --nocapture --test-threads=1)' }
        @{ Name = 'R266 sparse PE raw-byte Win32 read-only differential'; Run = '          $rawPages = @(& cargo.exe test --locked --offline --test sparse_raw_pages -- --nocapture --test-threads=1)' }
        @{ Name = 'R268 exact PE Win64 six-argument indirect IAT differential'; Run = '          $sixArgs = @(& cargo.exe test --locked --offline --test six_arg_import -- --nocapture --test-threads=1)' }
        @{ Name = 'R269 fixed PE owned Win64 thread IAT differential'; Run = '          $ownedThread = @(& cargo.exe test --locked --offline --test owned_thread_import -- --nocapture --test-threads=1)' }
        @{ Name = 'R269 native GPU failure witness differential'; Run = '          $fault = @(& cargo.exe test --locked --offline --test r256_gpu_fence_trace r269_native_gpu_failure_cannot_hide_behind_complete_success_receipt -- --exact --nocapture --test-threads=1)' }
        @{ Name = 'R258 bounded WER fail-fast signature differential'; Run = '          $wer = @(& pwsh -NoProfile -NonInteractive -File ./tests/r258-wer-crash.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R260 bounded x64 minidump and CLI differential'; Run = '          $dump = @(& cargo.exe test --locked --offline --test minidump_fault -- --nocapture --test-threads=1)' }
    )) {
        $stepPattern = '(?ms)^      - name: ' + [regex]::Escape($gate.Name) + '\n.*?(?=^      - name:|\z)'
        $step = [regex]::Match($nativeJob.Value, $stepPattern)
        $runPattern = '(?m)^      - name: ' + [regex]::Escape($gate.Name) + '\n        shell: pwsh\n        run: \|\n          \$ErrorActionPreference = ''Stop''$'
        $commandPattern = '(?m)^' + [regex]::Escape($gate.Run) + '$'
        if (-not $step.Success -or $step.Value -cnotmatch $runPattern -or $step.Value -cnotmatch $commandPattern) {
            throw ('R235_NATIVE_STEP_COMMAND_MISPLACED ' + $gate.Name)
        }
        # R242: parse the actual PowerShell run block, not YAML text. A required
        # command being present does not imply it will execute before an exit.
        $marker = "        run: |`n"
        $markerAt = $step.Value.IndexOf($marker, [StringComparison]::Ordinal)
        if ($markerAt -lt 0) { throw ('R242_NATIVE_RUN_BLOCK_MISSING ' + $gate.Name) }
        $payload = $step.Value.Substring($markerAt + $marker.Length)
        $body = [System.Collections.Generic.List[string]]::new()
        foreach ($line in ($payload -split "`n")) {
            if ($line.StartsWith('          ')) {
                [void]$body.Add($line.Substring(10))
            } elseif ([string]::IsNullOrWhiteSpace($line)) {
                [void]$body.Add('')
            } else {
                break # A dedented YAML comment or next property ends the script.
            }
        }
        $tokens = $null
        $parseErrors = $null
        $scriptAst = [System.Management.Automation.Language.Parser]::ParseInput(
            ($body -join "`n"), [ref]$tokens, [ref]$parseErrors)
        if (@($parseErrors).Count -ne 0) {
            throw ('R242_NATIVE_RUN_SCRIPT_UNPARSEABLE ' + $gate.Name + ' reason=' +
                   (@($parseErrors | ForEach-Object { $_.Message }) -join ' | '))
        }
        $transfers = @($scriptAst.FindAll({
            param($node)
            ($node -is [System.Management.Automation.Language.ExitStatementAst]) -or
            ($node -is [System.Management.Automation.Language.ReturnStatementAst])
        }, $true))
        if ($transfers.Count -ne 0) {
            throw ('R242_NATIVE_SCRIPT_EARLY_SUCCESS ' + $gate.Name +
                   ' line=' + $transfers[0].Extent.StartLineNumber)
        }
        # R246: bare break/continue may end a PowerShell step with exit 0.
        # Reject such control transfers, including nested scriptblocks, in
        # these required native CI steps before checking direct command shape.
        $earlyTransfers = @($scriptAst.FindAll({
            param($node)
            ($node -is [System.Management.Automation.Language.BreakStatementAst]) -or
            ($node -is [System.Management.Automation.Language.ContinueStatementAst])
        }, $true))
        if ($earlyTransfers.Count -ne 0) {
            throw ('R246_NATIVE_SCRIPT_EARLY_TRANSFER ' + $gate.Name +
                   ' line=' + $earlyTransfers[0].Extent.StartLineNumber)
        }
        # R271: a top-level native exit + four exact test witnesses must
        # fail closed before reporting a shader precompile success.
        if ($gate.Name -ceq 'R271 DXIL source-keyed precompile cache differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                $_.Extent.Text.Contains('R271_PRECOMPILE_NATIVE_CI_FAILED')
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R271_PRECOMPILE_NATIVE_CI_FAILED')) {
                throw 'R271_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            foreach ($token in @('$LASTEXITCODE', '$cacheResults', '-cnotcontains',
                'R271_DXIL_PRECOMPILE_HIT_MISS_PASS cases=2',
                'R271_DXIL_PRECOMPILE_NO_REWRITE_PASS',
                'R271_DXIL_PRECOMPILE_INVALIDATION_PASS cases=3',
                'R271_DXIL_PRECOMPILE_NEGATIVES_PASS cases=4',
                'R272_SOURCE_PREPROCESSOR_NEGATIVES_PASS cases=2',
                'R279_DXIL_FORGED_DIGEST_MAGIC_NEGATIVE_PASS cases=1',
                'R280_DXBC_CONTAINER_SIZE_NEGATIVE_PASS cases=1',
                'R284_DXBC_PART_BOUNDS_NEGATIVES_PASS cases=2',
                'R285_DXBC_PART_SPAN_NEGATIVES_PASS cases=2',
                'R271_OWNED_TEST_SCRATCH_CLEANED')) {
                if (-not $condition.Contains($token)) {
                    throw ('R271_NATIVE_CI_GUARD_MISSING ' + $token)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R271_PRECOMPILE_NATIVE_CI_PASS'$") {
                throw 'R271_NATIVE_CI_SUCCESS_WITNESS_MISSING'
            }
        }
        # R244: a matching YAML source line is not an executable command.
        # The invocation must be one direct statement of this step's script.
        # Reject unreachable if/function bodies and text inside here-strings.
        $directCalls = @($scriptAst.EndBlock.Statements | Where-Object {
            ($_ -is [System.Management.Automation.Language.AssignmentStatementAst]) -and
            ($_.Extent.Text.Trim() -ceq $gate.Run.Trim())
        })
        if ($directCalls.Count -ne 1) {
            throw ('R244_NATIVE_REQUIRED_COMMAND_NOT_TOPLEVEL ' + $gate.Name)
        }
        if ($gate.Name -ceq 'R253 first-hop redacted import coverage differential') {
            $marker = 'R253_FIRST_HOP_REDACTED_CANDIDATE_PASS positives=1 negatives=2'
            $conditions = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains($marker))
            })
            if ($conditions.Count -ne 1 -or
                -not $conditions[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -or
                -not $conditions[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -or
                $conditions[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $conditions[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $conditions[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R253_NATIVE_FIRST_HOP_ORACLE_FAILED')) {
                throw 'R253_NATIVE_WITNESS_NOT_FAIL_CLOSED'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R253_FIRST_HOP_NATIVE_CI_PASS'$") {
                throw 'R253_NATIVE_SUCCESS_MARKER_MISSING'
            }
        }
        # R257 external process observer: CI must execute synthetic tests.
        # Missing child test or its witness is a failure, not advisory output.
        if ($gate.Name -ceq 'R257 read-only external runtime observer selftest') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R257_OBSERVER_CI_SELFTEST_FAILED'))
            })
            if ($guards.Count -ne 1 -or
                $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                -not ($guards[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('$probe') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R257_NATIVE_OBSERVER_CONTRACT_PASS cases=5')) -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R257_OBSERVER_CI_NOT_FAIL_CLOSED'
            }
        }
        if ($gate.Name -ceq 'R255 first-uncovered import-coordinate differential') {
            $marker = 'R255_FIRST_NON_CANDIDATE_DIFFERENTIAL_PASS cases=5'
            $conditions = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains($marker))
            })
            if ($conditions.Count -ne 1 -or
                -not $conditions[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -or
                -not $conditions[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -or
                $conditions[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $conditions[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $conditions[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R255_NATIVE_FIRST_DIFFERENCE_FAILED')) {
                throw 'R255_NATIVE_WITNESS_NOT_FAIL_CLOSED'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R255_FIRST_UNCOVERED_NATIVE_CI_PASS'$") {
                throw 'R255_NATIVE_SUCCESS_MARKER_MISSING'
            }
        }
        # R258: WER parser uses synthetic input only. Require a checked,
        # top-level child-process exit and the exact bounded report witness.
        if ($gate.Name -ceq 'R258 bounded WER fail-fast signature differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R258_WER_CI_DIFFERENTIAL_FAILED'))
            })
            if ($guards.Count -ne 1 -or
                $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                -not ($guards[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('$wer') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R258_NATIVE_WER_CONTRACT_PASS cases=9')) -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R258_WER_NATIVE_CI_NOT_FAIL_CLOSED'
            }
        }
        # R261: the actual native Rust test must emit two assertions and
        # its failure must be a top-level throw, not advisory stdout.
        if ($gate.Name -ceq 'R261 bounded live DXGI telemetry differential') {
            $conditions = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R261_GPU_LIVE_CI_FAILED'))
            })
            if ($conditions.Count -ne 1 -or
                $conditions[0].Clauses.Count -ne 1 -or
                $null -ne $conditions[0].ElseClause -or
                -not ($conditions[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -and
                      $conditions[0].Clauses[0].Item1.Extent.Text.Contains('$live') -and
                      $conditions[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $conditions[0].Clauses[0].Item1.Extent.Text.Contains('R261_LIVE_DXGI_FIELDS_REJECTED cases=4') -and
                      $conditions[0].Clauses[0].Item1.Extent.Text.Contains('R261_LIVE_OVERBUDGET_ALLOWED cases=1')) -or
                $conditions[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $conditions[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R261_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R261_GPU_LIVE_NATIVE_CI_PASS'$") {
                throw 'R261_NATIVE_SUCCESS_MARKER_MISSING'
            }
        }
        # R264: public API-set lookup is advisory only. Require actual native
        # execution, exact witnesses and a top-level fail-closed throw.
        if ($gate.Name -ceq 'R264 public API-set loader first-gap differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R264_APISET_NATIVE_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R264_APISET_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            foreach ($requiredToken in @('$LASTEXITCODE', '$apiSetProbe', '-notlike',
                'R264_SINGLE_SCAN_FIRST_GAP_PASS',
                'R264_APISET_LOADER_NAME_ONLY_PASS',
                'R264_V110_PUBLIC_APISET_LOADER_PASS',
                'R264_APISET_CASE_MODULE_ORDINAL_NEGATIVES_PASS cases=4',
                'R264_CORRUPT_IAT_NO_PARTIAL_OBSERVATION_PASS')) {
                if (-not $condition.Contains($requiredToken)) {
                    throw ('R264_APISET_NATIVE_CI_GUARD_MISSING ' + $requiredToken)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R264_APISET_NATIVE_CI_PASS'$") {
                throw 'R264_APISET_NATIVE_CI_SUCCESS_MARKER_MISSING'
            }
        }
        # R263: required native host-name probe must actually execute, fail on
        # child nonzero or any missing positive/negative witness, and throw.
        if ($gate.Name -ceq 'R263 bounded first-gap host export name differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R263_HOST_NAME_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R263_NATIVE_HOST_NAME_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            foreach ($requiredToken in @('$LASTEXITCODE', '$hostProbe', '-notlike',
                'R263_PUBLIC_HOST_NAME_ONLY_PASS',
                'R263_WRONG_CASE_MODULE_ORDINAL_REJECTED cases=3',
                'R263_LATE_CORRUPT_IAT_NO_RECEIPT_PASS',
                'R264_SINGLE_VALIDATED_IMPORT_PASS',
                'R264_LATE_INVALID_IAT_NO_ADVISORY_PASS')) {
                if (-not $condition.Contains($requiredToken)) {
                    throw ('R263_NATIVE_HOST_NAME_GUARD_MISSING ' + $requiredToken)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R263_FIRST_GAP_HOST_NAME_CI_PASS'$") {
                throw 'R263_NATIVE_HOST_NAME_SUCCESS_MARKER_MISSING'
            }
        }
        # R260: checked native x64 synthetic dump/CLI test must execute.
        # Validate an enabled top-level native child exit and all three
        # independent witness markers; YAML text alone is insufficient.
        if ($gate.Name -ceq 'R260 bounded x64 minidump and CLI differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R260_MINIDUMP_CI_DIFFERENTIAL_FAILED'))
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R260_MINIDUMP_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            foreach ($requiredMarker in @('$LASTEXITCODE', '$dump', '-notlike',
                'R260_MINIDUMP_SYNTHETIC_PASS cases=9 negatives=8',
                'R260_MINIDUMP_CLI_ROUNDTRIP_PASS',
                'R260_MINIDUMP_CLI_BAD_MAGIC_REJECTED_PASS')) {
                if (-not $condition.Contains($requiredMarker)) {
                    throw ('R260_MINIDUMP_NATIVE_GUARD_MISSING ' + $requiredMarker)
                }
            }
        }
        # R266: source-bind native raw-page materialization to four exact
        # hardware-executed witnesses and a top-level failure guard.
        if ($gate.Name -ceq 'R266 sparse PE raw-byte Win32 read-only differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R266_NATIVE_RAW_PAGE_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or
                $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                -not ($guards[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('$rawPages') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R266_RAW_PAGE_ORACLE_PASS reserved=201326592 committed=12288 pages=3 guest_executed=0') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R266_FILE_METADATA_NEGATIVES_PASS cases=5') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R266_PAGE_PRECOMMIT_NEGATIVES_PASS cases=7') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R266_PAGE_COPY_RELEASE_PASS cycles=64 guest_executed=0')) -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R266_NATIVE_RAW_PAGE_CI_FAILED')) {
                throw 'R266_NATIVE_RAW_PAGE_CI_NOT_FAIL_CLOSED'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R266_NATIVE_RAW_PAGE_CI_PASS cases=4'$") {
                throw 'R266_NATIVE_RAW_PAGE_CI_WITNESS_MISSING'
            }
        }
        # R268: machine-code Win64 six-argument native execution must be
        # top-level, exit-checked and bound to all three independent witnesses.
        if ($gate.Name -ceq 'R268 exact PE Win64 six-argument indirect IAT differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R268_SIX_ARG_NATIVE_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R268_SIX_ARG_NATIVE_CI_FAILED')) {
                throw 'R268_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            # Exact harness lines, not wildcard substrings: cases=100 must
            # never satisfy a cases=10 witness on a green cargo invocation.
            foreach ($requiredMarker in @(
                '$LASTEXITCODE -ne 0',
                '($sixArgs -cnotcontains ''test r268_six_win64_arguments_survive_indirect_iat_call ... R268_SIX_ARG_IAT_NATIVE_PASS cases=10'')',
                '($sixArgs -cnotcontains ''test r268_nonallowlisted_machine_and_import_mutations_are_rejected ... R268_SIX_ARG_MUTANTS_REJECTED cases=12'')',
                '($sixArgs -cnotcontains ''test r268_repeat_native_wx_iat_and_unwind_lifetimes ... R268_SIX_ARG_LIFETIME_PASS iterations=32'')'
            )) {
                if (-not $condition.Contains($requiredMarker)) {
                    throw ('R269_NATIVE_CI_EXACT_WITNESS_MISSING ' + $requiredMarker)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R268_SIX_ARG_CI_PASS cases=3'$") {
                throw 'R268_NATIVE_CI_SUCCESS_MARKER_MISSING'
            }
        }
        # R269: enforce exit and all three witnesses on the same top-level
        # failing branch, not merely a positive marker in a log comment.
        if ($gate.Name -ceq 'R269 fixed PE owned Win64 thread IAT differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R269_OWNED_THREAD_IAT_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R269_OWNED_THREAD_IAT_CI_FAILED')) {
                throw 'R269_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            foreach ($marker in @(
                '$LASTEXITCODE', '$ownedThread', '-notlike',
                'R269_GUEST_IAT_OWNED_THREAD_PASS cases=4',
                'R269_GUEST_IAT_NEGATIVES_PASS cases=15',
                'R269_GUEST_IAT_THREAD_LIFETIME_PASS iterations=32'
            )) {
                if (-not $condition.Contains($marker)) {
                    throw ('R269_NATIVE_CI_REQUIRED_MARKER_MISSING ' + $marker)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R269_OWNED_THREAD_IAT_NATIVE_CI_PASS cases=3'$") {
                throw 'R269_NATIVE_CI_SUCCESS_MARKER_MISSING'
            }
        }
        # R269: native GPU fault evidence must be a top-level, fail-closed
        # test with an exit check and its exact negative witness.
        if ($gate.Name -ceq 'R269 native GPU failure witness differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R269_NATIVE_GPU_FAULT_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R269_NATIVE_GPU_FAULT_CI_FAILED')) {
                throw 'R269_NATIVE_GPU_FAULT_CI_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            foreach ($token in @('$LASTEXITCODE', '$fault', '-notlike',
                'R269_GPU_FAULT_WITNESS_NEGATIVES_PASS cases=10')) {
                if (-not $condition.Contains($token)) {
                    throw ('R269_GPU_FAULT_CI_GUARD_MISSING ' + $token)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R269_NATIVE_GPU_FAULT_CI_PASS'$") {
                throw 'R269_GPU_FAULT_CI_WITNESS_MISSING'
            }
        }
        # R264: source-bind all four native OS page-state witnesses to an
        # actual top-level guard that throws on native failure or missing output.
        if ($gate.Name -ceq 'R264 Windows sparse virtual memory ownership differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R264_SPARSE_VM_NATIVE_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or
                $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                -not ($guards[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('$vm') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R264_VIRTUAL_RESERVE_SELECTIVE_COMMIT_PASS reserved=201326592 committed=8192') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R264_PRECOMMIT_FAIL_CLOSED_PASS negatives=7') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R264_MALFORMED_RESERVATION_REJECTED cases=5') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R264_RELEASE_CYCLES_PASS cycles=32 guest_executed=0')) -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R264_SPARSE_VM_NATIVE_CI_FAILED')) {
                throw 'R264_SPARSE_VM_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R264_SPARSE_VM_NATIVE_CI_PASS cases=4'$") {
                throw 'R264_SPARSE_VM_SUCCESS_MARKER_MISSING'
            }
        }
        # R262: the native Rust executable test must run and report four
        # unique observations before a source-bound CI success witness.
        if ($gate.Name -ceq 'R262 sparse PE image header-only native differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R262_SPARSE_NATIVE_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or
                $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                -not ($guards[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('$sparse') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R262_LARGE_LAYOUT_CLI_PASS') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R262_SPARSE_NEGATIVES_PASS cases=7') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R262_HEADER_ONLY_PLAN_PASS file_virtual=1073741824 header_read_limit=2048') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R262_REORDERED_NONOVERLAP_PASS')) -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R262_SPARSE_NATIVE_CI_FAILED')) {
                throw 'R262_SPARSE_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R262_SPARSE_NATIVE_CI_PASS cases=4'$") {
                throw 'R262_SPARSE_SUCCESS_MARKER_MISSING'
            }
        }
        # R255: audit witnesses must come from one directly executed test,
        # with nonzero native exit or absent result causing a top-level throw.
        if ($gate.Name -ceq 'R255 source-bound import contract audit differential') {
            $r255Markers = @(
                'R253_CONTRACT_FIRST_GAP_CLI_PASS'
                'R253_LATE_INVALID_ORDINAL_NO_PARTIAL_RECEIPT_PASS'
                'R253_DLL_CASE_AND_SYMBOL_CASE_DIFFERENTIAL_PASS'
                'R253_MALFORMED_IAT_NO_PARTIAL_RECEIPT_PASS'
                'R253_SHARED_PARSER_DIFFERENTIAL_PASS positives=2 negatives=2'
                'R256_APISET_BOOST_FIRST_IMPORT_PASS'
                'R256_APISET_CASE_VERSION_DIFFERENTIAL_PASS'
                'R256_ALL_KNOWN_APISET_STILL_NO_BOOT_PASS'
                'R256_APISET_ORDINAL_NO_INFERRED_NAME_PASS'
                'R256_APISET_LATE_INVALID_NO_PARTIAL_REPORT_PASS'
                'R257_APISET_PID_TID_SHARED_FIRST_HOP_PASS'
                'R257_APISET_PID_TID_NEGATIVES_PASS'
            )
            $assignments = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.AssignmentStatementAst]) -and
                ($_.Left.Extent.Text -ceq '$r255ExpectedMarkers')
            })
            if ($assignments.Count -ne 1) { throw 'R255_MARKER_SET_NOT_TOPLEVEL' }
            foreach ($marker in $r255Markers) {
                if (-not $assignments[0].Extent.Text.Contains("'" + $marker + "'")) {
                    throw ('R255_REQUIRED_MARKER_MISSING ' + $marker)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R256_APISET_TYPED_CONTRACT_CI_PASS cases=5'$") {
                throw 'R256_NATIVE_SUCCESS_MARKER_MISSING'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R257_APISET_PID_TID_CI_PASS cases=2'$") {
                throw 'R257_NATIVE_SUCCESS_MARKER_MISSING'
            }
            $nativeExit = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R255_IMPORT_CONTRACT_NATIVE_TEST_FAILED'))
            })
            if ($nativeExit.Count -ne 1 -or
                $nativeExit[0].Clauses.Count -ne 1 -or
                $null -ne $nativeExit[0].ElseClause -or
                $nativeExit[0].Clauses[0].Item1.Extent.Text -cnotmatch '\$LASTEXITCODE\s+-ne\s+0' -or
                $nativeExit[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $nativeExit[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R255_NATIVE_EXIT_NOT_FAIL_CLOSED'
            }
            $loops = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.ForEachStatementAst]) -and
                ($_.Extent.Text.Contains('foreach ($marker in $r255ExpectedMarkers)'))
            })
            if ($loops.Count -ne 1 -or $loops[0].Body.Statements.Count -ne 1 -or
                $loops[0].Body.Statements[0] -isnot [System.Management.Automation.Language.IfStatementAst]) {
                throw 'R255_MARKER_LOOP_NOT_TOPLEVEL'
            }
            $markerIf = $loops[0].Body.Statements[0]
            if ($markerIf.Clauses.Count -ne 1 -or
                $null -ne $markerIf.ElseClause -or
                -not ($markerIf.Clauses[0].Item1.Extent.Text.Contains('$audit') -and
                      $markerIf.Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $markerIf.Clauses[0].Item1.Extent.Text.Contains('$marker')) -or
                $markerIf.Clauses[0].Item2.Statements.Count -ne 1 -or
                $markerIf.Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $markerIf.Clauses[0].Item2.Statements[0].Extent.Text.Contains('R255_IMPORT_CONTRACT_WITNESS_MISSING')) {
                throw 'R255_MARKER_MISSING_NOT_FAIL_CLOSED'
            }
        }
        # R252: the R250 marker check must run at the top level of the
        # exact R234 native Windows step, after the real integration command.
        if ($gate.Name -ceq 'R234 fixed Win64 synthetic IAT callback differential') {
            $r250Markers = @(
                'R250_TWO_IMPORT_WIN64_ABI_PASS cases=6'
                'R250_TWO_IMPORT_MUTANTS_REJECTED cases=15'
                'R250_CLI_TWO_IMPORT_PASS positives=6 negatives=5'
                'R250_WIN32_HOST_IAT_NATIVE_PASS'
                'R250_HOST_IMPORT_MUTANTS_REJECTED cases=8'
                'R250_WIN32_HOST_IAT_CLI_PASS positives=1 negatives=2'
                'R250_NAMED_PID_HOST_ABI_PASS cases=6 negatives=8'
                'R250_CLI_PID_HOST_IAT_PASS positives=4 negatives=4'
            )
            $assignments = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.AssignmentStatementAst]) -and
                ($_.Left.Extent.Text -ceq '$r250ExpectedMarkers')
            })
            if ($assignments.Count -ne 1) {
                throw 'R252_R250_MARKER_ASSIGNMENT_NOT_TOPLEVEL'
            }
            foreach ($marker in $r250Markers) {
                if (-not $assignments[0].Extent.Text.Contains("'" + $marker + "'")) {
                    throw ('R252_R250_MARKER_MISSING ' + $marker)
                }
            }
            $loops = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.ForEachStatementAst]) -and
                ($_.Extent.Text.Contains('foreach ($marker in $r250ExpectedMarkers)')) -and
                ($_.Extent.Text.Contains('$bridgeResults')) -and
                ($_.Extent.Text.Contains('R250_REQUIRED_MARKER_MISSING'))
            })
            if ($loops.Count -ne 1) {
                throw 'R252_R250_ASSERTION_NOT_TOPLEVEL'
            }
            $loopBody = @($loops[0].Body.Statements)
            if ($loopBody.Count -ne 1 -or
                $loopBody[0] -isnot [System.Management.Automation.Language.IfStatementAst]) {
                throw 'R252_R250_IF_CHECK_NOT_DIRECT'
            }
            $ifAst = $loopBody[0]
            if ($ifAst.Clauses.Count -ne 1 -or $null -ne $ifAst.ElseClause) {
                throw 'R252_R250_IF_BRANCH_CHANGED'
            }
            $condition = $ifAst.Clauses[0].Item1.Extent.Text
            if (-not ($condition.Contains('$bridgeResults') -and
                      $condition.Contains('-notlike') -and
                      $condition.Contains('$marker'))) {
                throw 'R252_R250_CONDITION_CHANGED'
            }
            $ifBody = @($ifAst.Clauses[0].Item2.Statements)
            if ($ifBody.Count -ne 1 -or
                $ifBody[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $ifBody[0].Extent.Text.Contains('R250_REQUIRED_MARKER_MISSING')) {
                throw 'R252_R250_THROW_MISSING'
            }

            # R259: two new native execution witnesses must be produced by
            # the direct R234 bridge command and asserted in its own script.
            $r259Required = @(
                'R259_APISET_NATIVE_TWO_IMPORT_PASS'
                'R259_APISET_NEGATIVE_PASS mutants=7 oversized=1'
                'R259_APISET_LIFETIMES_PASS serial=256 parallel=256'
            )
            $r259Sets = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.AssignmentStatementAst]) -and
                ($_.Left.Extent.Text -ceq '$r259ExpectedMarkers')
            })
            if ($r259Sets.Count -ne 1) { throw 'R259_MARKER_ASSIGNMENT_NOT_TOPLEVEL' }
            foreach ($marker in $r259Required) {
                if (-not $r259Sets[0].Extent.Text.Contains("'" + $marker + "'")) {
                    throw ('R259_REQUIRED_MARKER_NOT_IN_SET ' + $marker)
                }
            }
            $r259Loops = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.ForEachStatementAst]) -and
                ($_.Extent.Text.Contains('foreach ($marker in $r259ExpectedMarkers)'))
            })
            if ($r259Loops.Count -ne 1 -or
                $r259Loops[0].Body.Statements.Count -ne 1 -or
                $r259Loops[0].Body.Statements[0] -isnot [System.Management.Automation.Language.IfStatementAst]) {
                throw 'R259_REQUIRED_LOOP_NOT_TOPLEVEL'
            }
            $r259If = $r259Loops[0].Body.Statements[0]
            if ($r259If.Clauses.Count -ne 1 -or $null -ne $r259If.ElseClause -or
                -not ($r259If.Clauses[0].Item1.Extent.Text.Contains('$bridgeResults') -and
                      $r259If.Clauses[0].Item1.Extent.Text.Contains('$marker') -and
                      $r259If.Clauses[0].Item1.Extent.Text.Contains('-notlike')) -or
                $r259If.Clauses[0].Item2.Statements.Count -ne 1 -or
                $r259If.Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $r259If.Clauses[0].Item2.Statements[0].Extent.Text.Contains('R259_REQUIRED_MARKER_MISSING')) {
                throw 'R259_MARKER_GATE_NOT_FAIL_CLOSED'
            }
            $r259Success = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_.Extent.Text.Trim() -ceq "Write-Output 'R259_APISET_NATIVE_CI_PASS cases=3'")
            })
            if ($r259Success.Count -ne 1) { throw 'R259_SUCCESS_WITNESS_NOT_TOPLEVEL' }
        }
    }
    # R244 must be checked in the same enabled R240 native compile/run step.
    $fenceStep = [regex]::Match($nativeJob.Value, '(?ms)^      - name: R240 native D3D12 copy fence selftest\n.*?(?=^      - name:|\z)')
    $fenceMarker = '              ''R244_FAIL_CLOSED_DIFFERENTIAL_PASS negatives=4 positive=1'','
    if (-not $fenceStep.Success -or -not @($fenceStep.Value.Split([char]10) | Where-Object { $_ -ceq $fenceMarker }).Count) {
        throw 'R244_FAIL_CLOSED_MARKER_NOT_BOUND_TO_NATIVE_GATE'
    }
    $r250Step = [regex]::Match($nativeJob.Value, '(?ms)^      - name: R250 native Win64 virtual unwind and SDK layout oracle\n.*?(?=^      - name:|\z)')
    if (-not $r250Step.Success -or
        $r250Step.Value -cnotmatch "(?m)^          Write-Output 'R250_NATIVE_UNWIND_CI_PASS'$") {
        throw 'R250_NATIVE_WITNESS_NOT_BOUND_TO_STEP'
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
        'on:'
        '  push:'
        '    branches: [main]'
        '  pull_request:'
        '    branches: [main]'
        '  workflow_dispatch:'
        '  windows-native:'
        '    needs: publication-policy'
        '    runs-on: windows-2022'
        '      - name: Exact native source identity'
        '      - name: Rust format'
        '        run: cargo fmt --all -- --check'
        '      - name: Strict Rust Clippy'
        '        run: cargo clippy --workspace --all-targets --locked -- -D warnings'
        '      - name: Native Rust regression tests'
        '        run: cargo test --workspace --locked -- --test-threads=1'
        '      - name: Cross-format Git blob SHA-1 and SHA-256'
        '      - name: Native executable build'
        '        run: cargo build --workspace --locked'
        '      - name: R285 source-bound native metadata CLI admission'
        '        shell: pwsh'
        '        run: |'
        '          $coverage = @(& $exe coverage $exe)'
        '          $triage = @(& $exe triage $exe)'
        '          Write-Output ''R285_NATIVE_CLI_SOURCE_BOUNDARY_PASS positives=2 negatives=1'''
        '      - name: R288 fail-closed owner admission mutation negative'
        '        shell: pwsh'
        '        run: |'
        '          pwsh -NoProfile -NonInteractive -File ./tests/r288-owner-title-admission.ps1'
        '          if ($LASTEXITCODE -ne 0) { throw ''R288_OWNER_ADMISSION_MUTATION_FAILED'' }'
        '          Write-Output ''R288_OWNER_ADMISSION_MUTATION_CI_PASS'''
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
        '          $r250ExpectedMarkers = @('
        '              ''R250_TWO_IMPORT_WIN64_ABI_PASS cases=6'','
        '              ''R250_TWO_IMPORT_MUTANTS_REJECTED cases=15'','
        '              ''R250_CLI_TWO_IMPORT_PASS positives=6 negatives=5'','
        '              ''R250_WIN32_HOST_IAT_NATIVE_PASS'','
        '              ''R250_HOST_IMPORT_MUTANTS_REJECTED cases=8'','
        '              ''R250_WIN32_HOST_IAT_CLI_PASS positives=1 negatives=2'','
        '              ''R250_NAMED_PID_HOST_ABI_PASS cases=6 negatives=8'','
        '              ''R250_CLI_PID_HOST_IAT_PASS positives=4 negatives=4'''
        '          )'
        '          foreach ($marker in $r250ExpectedMarkers) {'
        '            if (($bridgeResults -join "`n") -notlike (''*'' + $marker + ''*'')) {'
        '              throw (''R250_REQUIRED_MARKER_MISSING '' + $marker)'
        '            }'
        '          }'
        '          $r259ExpectedMarkers = @('
        '              ''R259_APISET_NATIVE_TWO_IMPORT_PASS'','
        '              ''R259_APISET_NEGATIVE_PASS mutants=7 oversized=1'','
        '              ''R259_APISET_LIFETIMES_PASS serial=256 parallel=256'''
        '          )'
        '          foreach ($marker in $r259ExpectedMarkers) {'
        '            if (($bridgeResults -join [Environment]::NewLine) -notlike (''*'' + $marker + ''*'')) {'
        '              throw (''R259_REQUIRED_MARKER_MISSING '' + $marker)'
        '            }'
        '          }'
        '          Write-Output ''R259_APISET_NATIVE_CI_PASS cases=3'''
        '      - name: R235 bounded host work budget differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $budgetResults = @(& cargo.exe test --locked --offline --test work_budget -- --nocapture --test-threads=1)'
        '      - name: R236 native DXGI budget ABI selftest'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $observedDxgi = @(& pwsh -NoProfile -NonInteractive -File ./tests/r236-dxgi-budget.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '      - name: R237 changing DXGI budget admission differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $dynamicResults = @(& cargo.exe test --locked --offline --test dxgi_admission -- --nocapture --test-threads=1)'
        '      - name: R240 native D3D12 copy fence selftest'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $d3d12Results = @(& pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '          $r244ExpectedMarkers = @('
        '              ''R244_FAIL_CLOSED_DIFFERENTIAL_PASS negatives=4 positive=1'','
        '              ''R240_NATIVE_D3D12_CI_SELFTEST_PASS'''
        '          )'
        '      - name: R271 DXIL source-keyed precompile cache differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $cacheResults = @(& pwsh -NoProfile -NonInteractive -File ./tests/r271-precompile-cache.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '          if ($LASTEXITCODE -ne 0 -or $cacheResults -cnotcontains ''R271_DXIL_PRECOMPILE_HIT_MISS_PASS cases=2'' -or $cacheResults -cnotcontains ''R271_DXIL_PRECOMPILE_NO_REWRITE_PASS'' -or $cacheResults -cnotcontains ''R271_DXIL_PRECOMPILE_INVALIDATION_PASS cases=3'' -or $cacheResults -cnotcontains ''R271_DXIL_PRECOMPILE_NEGATIVES_PASS cases=4'' -or $cacheResults -cnotcontains ''R272_SOURCE_PREPROCESSOR_NEGATIVES_PASS cases=2'' -or $cacheResults -cnotcontains ''R279_DXIL_FORGED_DIGEST_MAGIC_NEGATIVE_PASS cases=1'' -or $cacheResults -cnotcontains ''R280_DXBC_CONTAINER_SIZE_NEGATIVE_PASS cases=1'' -or $cacheResults -cnotcontains ''R284_DXBC_PART_BOUNDS_NEGATIVES_PASS cases=2'' -or $cacheResults -cnotcontains ''R285_DXBC_PART_SPAN_NEGATIVES_PASS cases=2'' -or $cacheResults -cnotcontains ''R271_OWNED_TEST_SCRATCH_CLEANED'') {'
        '            throw ''R271_PRECOMPILE_NATIVE_CI_FAILED'''
        '          }'
        '          $cacheResults | ForEach-Object { Write-Output $_ }'
        '          Write-Output ''R271_PRECOMPILE_NATIVE_CI_PASS'''
        '      - name: R259 native DXIL compute selftest'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $computeResults = @(& pwsh -NoProfile -NonInteractive -File ./tests/r259-dxil-compute.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '      - name: R250 native Win64 virtual unwind and SDK layout oracle'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $layout = @(& pwsh -NoProfile -NonInteractive -File ./tests/r250-win64-context-layout.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '          $native = @(& cargo.exe test --locked --offline --test import_bridge r250_cli_reconstructs_native_prolog_body_and_epilog -- --nocapture --test-threads=1)'
        '          Write-Output ''R250_NATIVE_UNWIND_CI_PASS'''
        '      - name: R253 first-hop redacted import coverage differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $firstHop = @(& cargo.exe test --locked --offline --test import_symbols r253_first_hop_coverage_is_redacted_and_never_admits_guest_execution -- --exact --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($firstHop -join "`n") -notlike ''*R253_FIRST_HOP_REDACTED_CANDIDATE_PASS positives=1 negatives=2*'')) {'
        '            throw ''R253_NATIVE_FIRST_HOP_ORACLE_FAILED'''
        '          }'
        '          Write-Output ''R253_FIRST_HOP_NATIVE_CI_PASS'''
        '      - name: R255 first-uncovered import-coordinate differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $uncovered = @(& cargo.exe test --locked --offline --test import_symbols r255_first_non_candidate_location_is_redacted_and_never_admits_guest_code -- --exact --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($uncovered -join "`n") -notlike ''*R255_FIRST_NON_CANDIDATE_DIFFERENTIAL_PASS cases=5*'')) {'
        '            throw ''R255_NATIVE_FIRST_DIFFERENCE_FAILED'''
        '          }'
        '          Write-Output ''R255_FIRST_UNCOVERED_NATIVE_CI_PASS'''
        '      - name: R255 source-bound import contract audit differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $audit = @(& cargo.exe test --locked --offline --test import_contracts -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0) { throw ''R255_IMPORT_CONTRACT_NATIVE_TEST_FAILED'' }'
        '          $r255ExpectedMarkers = @('
        '              ''R253_CONTRACT_FIRST_GAP_CLI_PASS'','
        '              ''R253_LATE_INVALID_ORDINAL_NO_PARTIAL_RECEIPT_PASS'','
        '              ''R253_DLL_CASE_AND_SYMBOL_CASE_DIFFERENTIAL_PASS'','
        '              ''R253_MALFORMED_IAT_NO_PARTIAL_RECEIPT_PASS'','
        '              ''R253_SHARED_PARSER_DIFFERENTIAL_PASS positives=2 negatives=2'','
        '              ''R256_APISET_BOOST_FIRST_IMPORT_PASS'','
        '              ''R256_APISET_CASE_VERSION_DIFFERENTIAL_PASS'','
        '              ''R256_ALL_KNOWN_APISET_STILL_NO_BOOT_PASS'','
        '              ''R256_APISET_ORDINAL_NO_INFERRED_NAME_PASS'','
        '              ''R256_APISET_LATE_INVALID_NO_PARTIAL_REPORT_PASS'','
        '              ''R257_APISET_PID_TID_SHARED_FIRST_HOP_PASS'','
        '              ''R257_APISET_PID_TID_NEGATIVES_PASS'''
        '          )'
        '          foreach ($marker in $r255ExpectedMarkers) {'
        '            if (($audit -join "`n") -notlike (''*'' + $marker + ''*'')) {'
        '              throw (''R255_IMPORT_CONTRACT_WITNESS_MISSING '' + $marker)'
        '            }'
        '          }'
        '          Write-Output ''R255_IMPORT_CONTRACT_CI_PASS cases=5'''
        '          Write-Output ''R256_APISET_TYPED_CONTRACT_CI_PASS cases=5'''
        '          Write-Output ''R257_APISET_PID_TID_CI_PASS cases=2'''
        '      - name: R257 read-only external runtime observer selftest'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $probe = @(& pwsh -NoProfile -NonInteractive -File ./tests/r257-victory-live.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '          if ($LASTEXITCODE -ne 0 -or (($probe -join "`n") -notlike ''*R257_NATIVE_OBSERVER_CONTRACT_PASS cases=5*'')) {'
        '            throw ''R257_OBSERVER_CI_SELFTEST_FAILED'''
        '          }'
        '      - name: R264 public API-set loader first-gap differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $apiSetProbe = @(& cargo.exe test --locked --offline --test import_contracts r264_ -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($apiSetProbe -join [Environment]::NewLine) -notlike ''*R264_SINGLE_SCAN_FIRST_GAP_PASS*'') -or (($apiSetProbe -join [Environment]::NewLine) -notlike ''*R264_APISET_LOADER_NAME_ONLY_PASS*'') -or (($apiSetProbe -join [Environment]::NewLine) -notlike ''*R264_V110_PUBLIC_APISET_LOADER_PASS*'') -or (($apiSetProbe -join [Environment]::NewLine) -notlike ''*R264_APISET_CASE_MODULE_ORDINAL_NEGATIVES_PASS cases=4*'') -or (($apiSetProbe -join [Environment]::NewLine) -notlike ''*R264_CORRUPT_IAT_NO_PARTIAL_OBSERVATION_PASS*'')) {'
        '            throw ''R264_APISET_NATIVE_CI_FAILED'''
        '          }'
        '          Write-Output ''R264_APISET_NATIVE_CI_PASS'''
        '      - name: R263 bounded first-gap host export name differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $hostProbe = @(& cargo.exe test --locked --offline --test import_contracts r26 -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($hostProbe -join [Environment]::NewLine) -notlike ''*R263_PUBLIC_HOST_NAME_ONLY_PASS*'') -or (($hostProbe -join [Environment]::NewLine) -notlike ''*R263_WRONG_CASE_MODULE_ORDINAL_REJECTED cases=3*'') -or (($hostProbe -join [Environment]::NewLine) -notlike ''*R263_LATE_CORRUPT_IAT_NO_RECEIPT_PASS*'') -or (($hostProbe -join [Environment]::NewLine) -notlike ''*R264_SINGLE_VALIDATED_IMPORT_PASS*'') -or (($hostProbe -join [Environment]::NewLine) -notlike ''*R264_LATE_INVALID_IAT_NO_ADVISORY_PASS*'')) {'
        '            throw ''R263_HOST_NAME_CI_FAILED'''
        '          }'
        '          Write-Output ''R263_FIRST_GAP_HOST_NAME_CI_PASS'''
        '      - name: R261 bounded live DXGI telemetry differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $live = @(& cargo.exe test --locked --offline --test r256_gpu_fence_trace r261_ -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($live -join "`n") -notlike ''*R261_LIVE_DXGI_FIELDS_REJECTED cases=4*'') -or (($live -join "`n") -notlike ''*R261_LIVE_OVERBUDGET_ALLOWED cases=1*'')) {'
        '            throw ''R261_GPU_LIVE_CI_FAILED'''
        '          }'
        '          Write-Output ''R261_GPU_LIVE_NATIVE_CI_PASS'''
        '      - name: R262 sparse PE image header-only native differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $sparse = @(& cargo.exe test --locked --offline --test sparse_layout -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($sparse -join [Environment]::NewLine) -notlike ''*R262_LARGE_LAYOUT_CLI_PASS*'') -or (($sparse -join [Environment]::NewLine) -notlike ''*R262_SPARSE_NEGATIVES_PASS cases=7*'') -or (($sparse -join [Environment]::NewLine) -notlike ''*R262_HEADER_ONLY_PLAN_PASS file_virtual=1073741824 header_read_limit=2048*'') -or (($sparse -join [Environment]::NewLine) -notlike ''*R262_REORDERED_NONOVERLAP_PASS*'')) {'
        '            throw ''R262_SPARSE_NATIVE_CI_FAILED'''
        '          }'
        '          Write-Output ''R262_SPARSE_NATIVE_CI_PASS cases=4'''
        '      - name: R264 Windows sparse virtual memory ownership differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $vm = @(& cargo.exe test --locked --offline --test sparse_vm -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($vm -join [Environment]::NewLine) -notlike ''*R264_VIRTUAL_RESERVE_SELECTIVE_COMMIT_PASS reserved=201326592 committed=8192*'') -or (($vm -join [Environment]::NewLine) -notlike ''*R264_PRECOMMIT_FAIL_CLOSED_PASS negatives=7*'') -or (($vm -join [Environment]::NewLine) -notlike ''*R264_MALFORMED_RESERVATION_REJECTED cases=5*'') -or (($vm -join [Environment]::NewLine) -notlike ''*R264_RELEASE_CYCLES_PASS cycles=32 guest_executed=0*'')) {'
        '            throw ''R264_SPARSE_VM_NATIVE_CI_FAILED'''
        '          }'
        '          Write-Output ''R264_SPARSE_VM_NATIVE_CI_PASS cases=4'''
        '      - name: R266 sparse PE raw-byte Win32 read-only differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $rawPages = @(& cargo.exe test --locked --offline --test sparse_raw_pages -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($rawPages -join [Environment]::NewLine) -notlike ''*R266_RAW_PAGE_ORACLE_PASS reserved=201326592 committed=12288 pages=3 guest_executed=0*'') -or (($rawPages -join [Environment]::NewLine) -notlike ''*R266_FILE_METADATA_NEGATIVES_PASS cases=5*'') -or (($rawPages -join [Environment]::NewLine) -notlike ''*R266_PAGE_PRECOMMIT_NEGATIVES_PASS cases=7*'') -or (($rawPages -join [Environment]::NewLine) -notlike ''*R266_PAGE_COPY_RELEASE_PASS cycles=64 guest_executed=0*'')) {'
        '            throw ''R266_NATIVE_RAW_PAGE_CI_FAILED'''
        '          }'
        '          Write-Output ''R266_NATIVE_RAW_PAGE_CI_PASS cases=4'''
        '      - name: R268 exact PE Win64 six-argument indirect IAT differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $sixArgs = @(& cargo.exe test --locked --offline --test six_arg_import -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or ($sixArgs -cnotcontains ''test r268_six_win64_arguments_survive_indirect_iat_call ... R268_SIX_ARG_IAT_NATIVE_PASS cases=10'') -or ($sixArgs -cnotcontains ''test r268_nonallowlisted_machine_and_import_mutations_are_rejected ... R268_SIX_ARG_MUTANTS_REJECTED cases=12'') -or ($sixArgs -cnotcontains ''test r268_repeat_native_wx_iat_and_unwind_lifetimes ... R268_SIX_ARG_LIFETIME_PASS iterations=32'')) {'
        '            throw ''R268_SIX_ARG_NATIVE_CI_FAILED'''
        '          }'
        '          $sixArgs | ForEach-Object { Write-Output $_ }'
        '          Write-Output ''R268_SIX_ARG_CI_PASS cases=3'''
        '      - name: R269 fixed PE owned Win64 thread IAT differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $ownedThread = @(& cargo.exe test --locked --offline --test owned_thread_import -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($ownedThread -join [Environment]::NewLine) -notlike ''*R269_GUEST_IAT_OWNED_THREAD_PASS cases=4*'') -or (($ownedThread -join [Environment]::NewLine) -notlike ''*R269_GUEST_IAT_NEGATIVES_PASS cases=15*'') -or (($ownedThread -join [Environment]::NewLine) -notlike ''*R269_GUEST_IAT_THREAD_LIFETIME_PASS iterations=32*'')) {'
        '            throw ''R269_OWNED_THREAD_IAT_CI_FAILED'''
        '          }'
        '          $ownedThread | ForEach-Object { Write-Output $_ }'
        '          Write-Output ''R269_OWNED_THREAD_IAT_NATIVE_CI_PASS cases=3'''
        '      - name: R269 native GPU failure witness differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $fault = @(& cargo.exe test --locked --offline --test r256_gpu_fence_trace r269_native_gpu_failure_cannot_hide_behind_complete_success_receipt -- --exact --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($fault -join [Environment]::NewLine) -notlike ''*R269_GPU_FAULT_WITNESS_NEGATIVES_PASS cases=10*'')) {'
        '            throw ''R269_NATIVE_GPU_FAULT_CI_FAILED'''
        '          }'
        '          $fault | ForEach-Object { Write-Output $_ }'
        '          Write-Output ''R269_NATIVE_GPU_FAULT_CI_PASS'''
        '      - name: R258 bounded WER fail-fast signature differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $wer = @(& pwsh -NoProfile -NonInteractive -File ./tests/r258-wer-crash.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '          if ($LASTEXITCODE -ne 0 -or (($wer -join "`n") -notlike ''*R258_NATIVE_WER_CONTRACT_PASS cases=9*'')) {'
        '            throw ''R258_WER_CI_DIFFERENTIAL_FAILED'''
        '          }'
        '      - name: R260 bounded x64 minidump and CLI differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $dump = @(& cargo.exe test --locked --offline --test minidump_fault -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or'
        '              (($dump -join "`n") -notlike ''*R260_MINIDUMP_SYNTHETIC_PASS cases=9 negatives=8*'') -or'
        '              (($dump -join "`n") -notlike ''*R260_MINIDUMP_CLI_ROUNDTRIP_PASS*'') -or'
        '              (($dump -join "`n") -notlike ''*R260_MINIDUMP_CLI_BAD_MAGIC_REJECTED_PASS*'')) {'
        '            throw ''R260_MINIDUMP_CI_DIFFERENTIAL_FAILED'''
        '          }'
    ) -join [Environment]::NewLine
    Assert-NativeCi $nativeFixture
    # R271: an omitted manual trigger must fail before native gate acceptance.
    $withoutDispatch = $nativeFixture.Replace('  workflow_dispatch:', '')
    $caught = $false
    try { Assert-NativeCi $withoutDispatch } catch {
        $caught = $_.Exception.Message -ceq 'R271_EXACT_MAIN_DISPATCH_REQUIRED'
    }
    if (-not $caught) { throw 'R271_MANUAL_DISPATCH_FAIL_OPEN' }
    Write-Output 'R271_MANUAL_DISPATCH_NEGATIVE_PASS cases=1'
    # R275: manual workflow success is not a PR merge-context status.
    # Both default-branch push and pull_request triggers are mandatory.
    $separator = [Environment]::NewLine
    $requiredEvents = @(
        ('  push:' + $separator + '    branches: [main]')
        ('  pull_request:' + $separator + '    branches: [main]')
    )
    foreach ($event in $requiredEvents) {
        if (-not $nativeFixture.Contains($event)) { throw 'R275_CI_EVENT_FIXTURE_DRIFT' }
        foreach ($mutation in @('', $event.Replace('[main]', '[dev]'))) {
            $mutant = $nativeFixture.Replace($event, $mutation)
            if ($mutant -ceq $nativeFixture) { throw 'R275_EVENT_MUTANT_NOT_APPLIED' }
            $caught = $false
            try { Assert-NativeCi $mutant } catch {
                $caught = $_.Exception.Message -ceq 'R275_DEFAULT_BRANCH_EVENT_REQUIRED'
            }
            if (-not $caught) { throw 'R275_EVENT_TRIGGER_FAIL_OPEN' }
        }
    }
    Write-Output 'R275_DEFAULT_BRANCH_EVENT_NEGATIVES_PASS cases=4'
    # R277: duplicated or missing root event map must never get a PASS.
    foreach ($mutant in @(
        $nativeFixture.Replace('on:', ''),
        ($nativeFixture + [Environment]::NewLine + 'on:' + [Environment]::NewLine + '  workflow_dispatch:')
    )) {
        if ($mutant -ceq $nativeFixture) { throw 'R277_ROOT_EVENT_MUTANT_NOT_APPLIED' }
        $caught = $false
        try { Assert-NativeCi $mutant } catch {
            $caught = $_.Exception.Message -ceq 'R277_ON_BLOCK_REQUIRED'
        }
        if (-not $caught) { throw 'R277_EVENT_ROOT_FAIL_OPEN' }
    }
    Write-Output 'R277_EVENT_ROOT_NEGATIVES_PASS cases=2'
    # R252 test-first: losing a mandatory R250 marker or its assertion must fail.
    $r252Mutations = @(
        '              ''R250_TWO_IMPORT_WIN64_ABI_PASS cases=6'','
        '              ''R250_CLI_PID_HOST_IAT_PASS positives=4 negatives=4'''
        '              throw (''R250_REQUIRED_MARKER_MISSING '' + $marker)'
    )
    foreach ($removed in $r252Mutations) {
        $mutant = $nativeFixture.Replace($removed, '')
        if ($removed -like '*R250_CLI_PID_HOST_IAT_PASS*') {
            # Removing the final array element must also remove the previous comma.
            $mutant = $mutant.Replace(
                "              'R250_NAMED_PID_HOST_ABI_PASS cases=6 negatives=8',",
                "              'R250_NAMED_PID_HOST_ABI_PASS cases=6 negatives=8'")
        }
        if ($mutant -ceq $nativeFixture) { throw 'R252_MUTANT_NOT_APPLIED' }
        $caught = $false
        try { Assert-NativeCi $mutant } catch {
            $caught = $_.Exception.Message -like 'R252_*'
        }
        if (-not $caught) { throw ('R252_R250_MARKER_FAIL_OPEN ' + $removed) }
    }
    $r252NoThrow = $nativeFixture.Replace(
        '              throw (''R250_REQUIRED_MARKER_MISSING '' + $marker)',
        '              Write-Output (''R250_REQUIRED_MARKER_MISSING '' + $marker)')
    $caught = $false
    try { Assert-NativeCi $r252NoThrow } catch {
        $caught = $_.Exception.Message -like 'R252_*'
    }
    if (-not $caught) { throw 'R252_NO_THROW_MARKER_CHECK_ACCEPTED' }
    Write-Output 'R252_R250_MARKER_NEGATIVES_PASS cases=4'
    foreach ($drop in @('    needs: publication-policy', '      - name: Native Rust regression tests', '      - name: Cross-format Git blob SHA-1 and SHA-256', '      - name: R228 bounded native import scan', '      - name: Native executable positive and negative', '      - name: R222 native Windows import TLS differential', '          $observed = @(& $script -RepoRoot $env:GITHUB_WORKSPACE)', '      - name: R230 native x64 machine code differential', '          $entryResults = @(& cargo.exe test --locked --offline --test native_entry -- --nocapture --test-threads=1)', '      - name: R233 fixed synthetic PE entry differential', '          $mappedResults = @(& cargo.exe test --locked --offline --test mapped_entry -- --nocapture --test-threads=1)', '      - name: R234 fixed Win64 synthetic IAT callback differential', '          $bridgeResults = @(& cargo.exe test --locked --offline --test import_bridge -- --nocapture --test-threads=1)', '      - name: R235 bounded host work budget differential', '          $budgetResults = @(& cargo.exe test --locked --offline --test work_budget -- --nocapture --test-threads=1)')) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $_.Exception.Message -like 'R211_NATIVE_CI_INCOMPLETE *' }
        if (-not $caught) { throw ('R216_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    # R287: a source-matched native CLI is not optional. Deleting each
    # required line from the actual workflow must fail closed.
    $r287Required = @(
        '      - name: R285 source-bound native metadata CLI admission'
        '          $coverage = @(& $exe coverage $exe)'
        '          $triage = @(& $exe triage $exe)'
        "          Write-Output 'R285_NATIVE_CLI_SOURCE_BOUNDARY_PASS positives=2 negatives=1'"
    )
    foreach ($requiredLine in $r287Required) {
        if (-not $nativeFixture.Contains($requiredLine)) { throw 'R287_CLI_FIXTURE_MISSING' }
        $mutant = $nativeFixture.Replace($requiredLine, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R287_NATIVE_CLI_GATE_FAIL_OPEN ' + $requiredLine) }
    }
    Write-Output 'R287_NATIVE_CLI_GATE_NEGATIVES_PASS cases=4'
    # R288: deleting the Windows mutation-test invocation or its fail gate
    # must not produce a green publication policy.
    $r288Required = @(
        '      - name: R288 fail-closed owner admission mutation negative'
        '          pwsh -NoProfile -NonInteractive -File ./tests/r288-owner-title-admission.ps1'
        '          if ($LASTEXITCODE -ne 0) { throw ''R288_OWNER_ADMISSION_MUTATION_FAILED'' }'
        "          Write-Output 'R288_OWNER_ADMISSION_MUTATION_CI_PASS'"
    )
    foreach ($requiredLine in $r288Required) {
        if (-not $nativeFixture.Contains($requiredLine)) { throw 'R288_CI_FIXTURE_MISSING' }
        $mutant = $nativeFixture.Replace($requiredLine, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $_.Exception.Message -like 'R211_NATIVE_CI_INCOMPLETE *' }
        if (-not $caught) { throw ('R288_CI_FAIL_OPEN ' + $requiredLine) }
    }
    Write-Output 'R288_OWNER_ADMISSION_CI_MUTANTS_PASS cases=4'
    # R235 - mutate the original full synthetic native job; expect rejection.
    $cargoCommands = @(
        '        run: cargo fmt --all -- --check'
        '        run: cargo clippy --workspace --all-targets --locked -- -D warnings'
        '        run: cargo test --workspace --locked -- --test-threads=1'
        '        run: cargo build --workspace --locked'
    )
    foreach ($command in $cargoCommands) {
        if (-not $nativeFixture.Contains($command)) { throw ('R235_NOOP_FIXTURE_MISSING ' + $command) }
        $mutant = $nativeFixture.Replace($command, "        run: Write-Output 'R235_NOOP'")
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R235_CARGO_NOOP_ACCEPTED ' + $command) }
    }
    Write-Output 'R235_CARGO_NOOP_MUTANTS_REJECTED cases=4'
    # R289: default-members must not silently exclude new workspace crates.
    foreach ($scoped in @(
        '        run: cargo clippy --workspace --all-targets --locked -- -D warnings'
        '        run: cargo test --workspace --locked -- --test-threads=1'
        '        run: cargo build --workspace --locked'
    )) {
        if (-not $nativeFixture.Contains($scoped)) { throw ('R289_SCOPE_FIXTURE_MISSING ' + $scoped) }
        $mutant = $nativeFixture.Replace($scoped, $scoped.Replace(' --workspace', ''))
        if ($mutant -ceq $nativeFixture) { throw 'R289_SCOPE_MUTATION_NOT_APPLIED' }
        $caught = $false
        try { Assert-NativeCi $mutant } catch {
            $caught = $_.Exception.Message -like 'R235_NATIVE_CARGO_COMMAND_MISMATCH*'
        }
        if (-not $caught) { throw 'R289_UNSCOPED_CARGO_ADMITTED' }
    }
    Write-Output 'R289_WORKSPACE_SCOPE_NEGATIVES_PASS cases=3'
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
    # R236 refuses a missing native DXGI step, missing exact invocation
    # and a command displaced into an unrelated CI step.
    $r236Command = '          $observedDxgi = @(& pwsh -NoProfile -NonInteractive -File ./tests/r236-dxgi-budget.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
    foreach ($drop in @('      - name: R236 native DXGI budget ABI selftest', $r236Command)) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R236_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    $misplaced = $nativeFixture.Replace($r236Command, '')
    $misplaced = $misplaced.Replace('      - name: Rust format', ($r236Command + "`n      - name: Rust format"))
    $caught = $false
    try { Assert-NativeCi $misplaced } catch { $caught = $true }
    if (-not $caught) { throw 'R236_MISPLACED_COMMAND_ACCEPTED' }
    Write-Output 'R236_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=3'
    # Fail closed on the R237 step or its command disappearing, being moved,
    # or being replaced by an advisory disabled command.
    $r237Command = '          $dynamicResults = @(& cargo.exe test --locked --offline --test dxgi_admission -- --nocapture --test-threads=1)'
    foreach ($drop in @('      - name: R237 changing DXGI budget admission differential', $r237Command)) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R237_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    $moved = $nativeFixture.Replace($r237Command, '')
    $moved = $moved.Replace('      - name: Rust format', ($r237Command + "`n      - name: Rust format"))
    $caught = $false
    try { Assert-NativeCi $moved } catch { $caught = $true }
    if (-not $caught) { throw 'R237_MISPLACED_NATIVE_GATE_ACCEPTED' }
    $disabled = $nativeFixture.Replace('      - name: R237 changing DXGI budget admission differential', "      - name: R237 changing DXGI budget admission differential`n        if: false")
    $caught = $false
    try { Assert-NativeCi $disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R237_SKIPPED_NATIVE_GATE_ACCEPTED' }
    Write-Output 'R237_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=4'
    # R240: original compiler + mutation controls must stay in a named,
    # enabled Windows native CI step with the exact executable invocation.
    $r240Step = '      - name: R240 native D3D12 copy fence selftest'
    $r240Cmd = '          $d3d12Results = @(& pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
    foreach ($drop in @($r240Step, $r240Cmd)) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R240_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    $moved = $nativeFixture.Replace($r240Cmd, '')
    $moved = $moved.Replace('      - name: Rust format', ($r240Cmd + [Environment]::NewLine + '      - name: Rust format'))
    $caught = $false
    try { Assert-NativeCi $moved } catch { $caught = $true }
    if (-not $caught) { throw 'R240_MISPLACED_NATIVE_GATE_ACCEPTED' }
    $skipped = $nativeFixture.Replace($r240Step, ($r240Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R240_SKIPPED_NATIVE_GATE_ACCEPTED' }
    Write-Output 'R240_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=4'
    $r259Step = '      - name: R259 native DXIL compute selftest'
    $r259Cmd = '          $computeResults = @(& pwsh -NoProfile -NonInteractive -File ./tests/r259-dxil-compute.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
    foreach ($drop in @($r259Step, $r259Cmd)) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R259_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    $disabled = $nativeFixture.Replace($r259Step, ($r259Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R259_SKIPPED_NATIVE_GATE_ACCEPTED' }
    Write-Output 'R259_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=3'
    # R271: each missing native witness, command, throw or disabled
    # workflow step must reject publication, not merely suppress a PASS.
    $r271Step = '      - name: R271 DXIL source-keyed precompile cache differential'
    $r271Missing = @(
        $r271Step
        '          $cacheResults = @(& pwsh -NoProfile -NonInteractive -File ./tests/r271-precompile-cache.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        'R271_DXIL_PRECOMPILE_HIT_MISS_PASS cases=2'
        'R271_DXIL_PRECOMPILE_NO_REWRITE_PASS'
        'R271_DXIL_PRECOMPILE_INVALIDATION_PASS cases=3'
        'R271_DXIL_PRECOMPILE_NEGATIVES_PASS cases=4'
        'R272_SOURCE_PREPROCESSOR_NEGATIVES_PASS cases=2'
        'R279_DXIL_FORGED_DIGEST_MAGIC_NEGATIVE_PASS cases=1'
        'R280_DXBC_CONTAINER_SIZE_NEGATIVE_PASS cases=1'
        'R284_DXBC_PART_BOUNDS_NEGATIVES_PASS cases=2'
        'R285_DXBC_PART_SPAN_NEGATIVES_PASS cases=2'
        'R271_OWNED_TEST_SCRATCH_CLEANED'
        '            throw ''R271_PRECOMPILE_NATIVE_CI_FAILED'''
        '          Write-Output ''R271_PRECOMPILE_NATIVE_CI_PASS'''
    )
    foreach ($missing in $r271Missing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R271_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R271_NATIVE_CI_FAIL_OPEN ' + $missing) }
    }
    $disabled271 = $nativeFixture.Replace($r271Step, ($r271Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabled271 } catch { $caught = $true }
    if (-not $caught) { throw 'R271_NATIVE_CI_DISABLED_ACCEPTED' }
    Write-Output 'R271_NATIVE_CI_NEGATIVES_PASS cases=14'
    # R250 RED: removing, relocating or disabling the SDK/Rust oracle
    # must make publication policy reject the workflow.
    $r250Step = '      - name: R250 native Win64 virtual unwind and SDK layout oracle'
    $r250Layout = '          $layout = @(& pwsh -NoProfile -NonInteractive -File ./tests/r250-win64-context-layout.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
    $r250Rust = '          $native = @(& cargo.exe test --locked --offline --test import_bridge r250_cli_reconstructs_native_prolog_body_and_epilog -- --nocapture --test-threads=1)'
    foreach ($drop in @($r250Step, $r250Layout, $r250Rust)) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R250_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    $moved = $nativeFixture.Replace($r250Layout, '')
    $moved = $moved.Replace('      - name: Rust format', ($r250Layout + [Environment]::NewLine + '      - name: Rust format'))
    $caught = $false
    try { Assert-NativeCi $moved } catch { $caught = $true }
    if (-not $caught) { throw 'R250_MISPLACED_NATIVE_GATE_ACCEPTED' }
    $skipped = $nativeFixture.Replace($r250Step, ($r250Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R250_SKIPPED_NATIVE_GATE_ACCEPTED' }
    $r250Marker = "          Write-Output 'R250_NATIVE_UNWIND_CI_PASS'"
    $withoutMarker = $nativeFixture.Replace($r250Marker, '')
    if ($withoutMarker -ceq $nativeFixture) { throw 'R250_MARKER_FIXTURE_MISSING' }
    $caught = $false
    try { Assert-NativeCi $withoutMarker } catch { $caught = $true }
    if (-not $caught) { throw 'R250_NATIVE_WITNESS_REMOVAL_ACCEPTED' }
    Write-Output 'R250_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=6'
    $r253Step = '      - name: R253 first-hop redacted import coverage differential'
    $r253Cmd = '          $firstHop = @(& cargo.exe test --locked --offline --test import_symbols r253_first_hop_coverage_is_redacted_and_never_admits_guest_execution -- --exact --nocapture --test-threads=1)'
    $r253Throw = '            throw ''R253_NATIVE_FIRST_HOP_ORACLE_FAILED'''
    foreach ($drop in @($r253Step, $r253Cmd, $r253Throw)) {
        if (-not $nativeFixture.Contains($drop)) { throw 'R253_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R253_MANDATORY_CI_CONTRACT_BYPASSED ' + $drop) }
    }
    $skipped = $nativeFixture.Replace($r253Step, ($r253Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R253_SKIPPED_CI_STEP_ACCEPTED' }
    Write-Output 'R253_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=4'
    # R255 first-uncovered coordinate evidence must be a distinct enabled CI gate.
    $r255CoordinateStep = '      - name: R255 first-uncovered import-coordinate differential'
    $r255CoordinateCmd = '          $uncovered = @(& cargo.exe test --locked --offline --test import_symbols r255_first_non_candidate_location_is_redacted_and_never_admits_guest_code -- --exact --nocapture --test-threads=1)'
    $r255CoordinateThrow = '            throw ''R255_NATIVE_FIRST_DIFFERENCE_FAILED'''
    foreach ($drop in @($r255CoordinateStep, $r255CoordinateCmd, $r255CoordinateThrow)) {
        if (-not $nativeFixture.Contains($drop)) { throw 'R255_COORDINATE_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R255_COORDINATE_CI_BYPASS ' + $drop) }
    }
    $skip = $nativeFixture.Replace($r255CoordinateStep, ($r255CoordinateStep + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $skip } catch { $caught = $true }
    if (-not $caught) { throw 'R255_COORDINATE_DISABLED_CI_ACCEPTED' }
    $noMarker = $nativeFixture.Replace("          Write-Output 'R255_FIRST_UNCOVERED_NATIVE_CI_PASS'", '')
    $caught = $false
    try { Assert-NativeCi $noMarker } catch { $caught = $true }
    if (-not $caught) { throw 'R255_COORDINATE_MISSING_MARKER_ACCEPTED' }
    Write-Output 'R255_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=5'
    # R255 test-first fail-open: the real contract test command and five
    # negative/positive witnesses must be required in native Windows CI.
    $r255Step = '      - name: R255 source-bound import contract audit differential'
    $r255Cmd = '          $audit = @(& cargo.exe test --locked --offline --test import_contracts -- --nocapture --test-threads=1)'
    $r255Marker = '              ''R253_CONTRACT_FIRST_GAP_CLI_PASS'','
    $r255Throw = '              throw (''R255_IMPORT_CONTRACT_WITNESS_MISSING '' + $marker)'
    foreach ($removed in @($r255Step, $r255Cmd, $r255Marker, $r255Throw)) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R255_MUTANT_NOT_APPLIED' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R255_CONTRACT_CI_FAIL_OPEN ' + $removed) }
    }
    $r255Skipped = $nativeFixture.Replace(
        $r255Step, ($r255Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $r255Skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R255_DISABLED_CONTRACT_STEP_ACCEPTED' }
    Write-Output 'R255_CONTRACT_CI_NEGATIVES_PASS cases=5'
    # R256 GREEN: removal of any one typed API-set witness, or its
    # native success marker, must be rejected by the real AST gate.
    $r256Witnesses = @(
        "              'R256_APISET_BOOST_FIRST_IMPORT_PASS',"
        "              'R256_APISET_CASE_VERSION_DIFFERENTIAL_PASS',"
        "              'R256_ALL_KNOWN_APISET_STILL_NO_BOOT_PASS',"
        "              'R256_APISET_ORDINAL_NO_INFERRED_NAME_PASS',"
        "              'R256_APISET_LATE_INVALID_NO_PARTIAL_REPORT_PASS'"
        "          Write-Output 'R256_APISET_TYPED_CONTRACT_CI_PASS cases=5'"
    )
    foreach ($removed in $r256Witnesses) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R256_MUTANT_NOT_APPLIED' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R256_APISET_CI_FAIL_OPEN ' + $removed) }
    }
    Write-Output 'R256_APISET_CI_NEGATIVES_PASS cases=6'
    # R257: source-bound real Win64 contract markers must survive in their native step.
    $r257Witnesses = @(
        "              'R257_APISET_PID_TID_SHARED_FIRST_HOP_PASS',"
        "              'R257_APISET_PID_TID_NEGATIVES_PASS'"
        "          Write-Output 'R257_APISET_PID_TID_CI_PASS cases=2'"
    )
    foreach ($removed in $r257Witnesses) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R257_CI_FIXTURE_NOT_APPLIED' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R257_APISET_CI_FAIL_OPEN ' + $removed) }
    }
    Write-Output 'R257_APISET_CI_NEGATIVES_PASS cases=3'
    # R257 RED controls: command loss, marker loss, throw loss and disabled step.
    $r257Step = '      - name: R257 read-only external runtime observer selftest'
    $r257Cmd = '          $probe = @(& pwsh -NoProfile -NonInteractive -File ./tests/r257-victory-live.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
    $r257Marker = 'R257_NATIVE_OBSERVER_CONTRACT_PASS cases=5'
    $r257Throw = '            throw ''R257_OBSERVER_CI_SELFTEST_FAILED'''
    foreach ($drop in @($r257Step, $r257Cmd, $r257Marker, $r257Throw)) {
        if (-not $nativeFixture.Contains($drop)) { throw 'R257_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R257_NATIVE_CI_FAIL_OPEN ' + $drop) }
    }
    $skipped = $nativeFixture.Replace($r257Step,
        ($r257Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R257_DISABLED_NATIVE_OBSERVER_STEP_ACCEPTED' }
    Write-Output 'R257_NATIVE_CI_NEGATIVES_PASS cases=5'
    # R258 GREEN: removing or disabling the native WER witness must
    # fail the same parser/AST gate used on the checked-in workflow.
    $r258Step = '      - name: R258 bounded WER fail-fast signature differential'
    $r258Command = '          $wer = @(& pwsh -NoProfile -NonInteractive -File ./tests/r258-wer-crash.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
    $r258Marker = 'R258_NATIVE_WER_CONTRACT_PASS cases=9'
    $r258Throw = '            throw ''R258_WER_CI_DIFFERENTIAL_FAILED'''
    foreach ($removed in @($r258Step, $r258Command, $r258Marker, $r258Throw)) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R258_NATIVE_WER_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R258_WER_NATIVE_CI_FAIL_OPEN ' + $removed) }
    }
    $r258Skipped = $nativeFixture.Replace($r258Step,
        ($r258Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $r258Skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R258_WER_DISABLED_CI_ACCEPTED' }
    Write-Output 'R258_WER_NATIVE_CI_NEGATIVES_PASS cases=5'
    # R259: removing either native Win64 call witness, the required throw
    # or the step-local successful assertion must be caught by the AST gate.
    $r259Mutants = @(
        "              'R259_APISET_NATIVE_TWO_IMPORT_PASS',"
        "              'R259_APISET_NEGATIVE_PASS mutants=7 oversized=1',"
        "              'R259_APISET_LIFETIMES_PASS serial=256 parallel=256'"
        '              throw (''R259_REQUIRED_MARKER_MISSING '' + $marker)'
        "          Write-Output 'R259_APISET_NATIVE_CI_PASS cases=3'"
    )
    foreach ($removed in $r259Mutants) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R259_MUTANT_NOT_APPLIED' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R259_NATIVE_CI_FAIL_OPEN ' + $removed) }
    }
    Write-Output 'R259_NATIVE_CI_NEGATIVES_PASS cases=5'

    # R261: mutation controls must reject name, command, throw, witnesses and skip.
    $r261Step = '      - name: R261 bounded live DXGI telemetry differential'
    $r261Command = '          $live = @(& cargo.exe test --locked --offline --test r256_gpu_fence_trace r261_ -- --nocapture --test-threads=1)'
    $r261Throw = '            throw ''R261_GPU_LIVE_CI_FAILED'''
    $r261Guard = 'R261_LIVE_DXGI_FIELDS_REJECTED cases=4'
    $r261OverBudget = 'R261_LIVE_OVERBUDGET_ALLOWED cases=1'
    foreach ($removed in @($r261Step, $r261Command, $r261Throw, $r261Guard, $r261OverBudget)) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R261_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R261_NATIVE_CI_FAIL_OPEN ' + $removed) }
    }
    $disabled = $nativeFixture.Replace($r261Step,
        ($r261Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R261_NATIVE_DISABLED_STEP_ACCEPTED' }
    Write-Output 'R261_NATIVE_CI_NEGATIVES_PASS cases=6'
    # R264: required command, markers, throw and enabled status must fail closed.
    $r264Step = '      - name: R264 public API-set loader first-gap differential'
    $r264Cmd = '          $apiSetProbe = @(& cargo.exe test --locked --offline --test import_contracts r264_ -- --nocapture --test-threads=1)'
    $r264Throw = '            throw ''R264_APISET_NATIVE_CI_FAILED'''
    $r264Single = 'R264_SINGLE_SCAN_FIRST_GAP_PASS'
    $r264Version2 = 'R264_APISET_LOADER_NAME_ONLY_PASS'
    $r264Version0 = 'R264_V110_PUBLIC_APISET_LOADER_PASS'
    $r264Negative = 'R264_APISET_CASE_MODULE_ORDINAL_NEGATIVES_PASS cases=4'
    $r264Malformed = 'R264_CORRUPT_IAT_NO_PARTIAL_OBSERVATION_PASS'
    $r264Success = "          Write-Output 'R264_APISET_NATIVE_CI_PASS'"
    foreach ($removed in @($r264Step, $r264Cmd, $r264Throw, $r264Single,
        $r264Version2, $r264Version0, $r264Negative, $r264Malformed, $r264Success)) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R264_NATIVE_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R264_NATIVE_CI_FAIL_OPEN ' + $removed) }
    }
    $r264Disabled = $nativeFixture.Replace($r264Step,
        ($r264Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $r264Disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R264_NATIVE_CI_DISABLED_STEP_ACCEPTED' }
    Write-Output 'R264_NATIVE_CI_NEGATIVES_PASS cases=10'
    # R263: fail-closed mutants of the real named Windows source gate.
    $r263Step = '      - name: R263 bounded first-gap host export name differential'
    $r263Cmd = '          $hostProbe = @(& cargo.exe test --locked --offline --test import_contracts r26 -- --nocapture --test-threads=1)'
    $r263Throw = '            throw ''R263_HOST_NAME_CI_FAILED'''
    $r263Positive = 'R263_PUBLIC_HOST_NAME_ONLY_PASS'
    $r263Negatives = 'R263_WRONG_CASE_MODULE_ORDINAL_REJECTED cases=3'
    $r263Malformed = 'R263_LATE_CORRUPT_IAT_NO_RECEIPT_PASS'
    $r263Success = "          Write-Output 'R263_FIRST_GAP_HOST_NAME_CI_PASS'"
    foreach ($removed in @($r263Step, $r263Cmd, $r263Throw, $r263Positive,
        $r263Negatives, $r263Malformed, $r263Success)) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R263_NATIVE_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R263_NATIVE_CI_FAIL_OPEN ' + $removed) }
    }
    $r263Disabled = $nativeFixture.Replace($r263Step,
        ($r263Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $r263Disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R263_NATIVE_CI_DISABLED_ACCEPTED' }
    Write-Output 'R263_NATIVE_CI_NEGATIVES_PASS cases=8'
    # R264: the same required R263/R264 step must verify the one-pass
    # count and late-invalid IAT negative; omission is not a green test.
    foreach ($witness in @('R264_SINGLE_VALIDATED_IMPORT_PASS',
        'R264_LATE_INVALID_IAT_NO_ADVISORY_PASS')) {
        if (-not $nativeFixture.Contains($witness)) { throw 'R264_NATIVE_FIXTURE_DRIFT' }
        $missing = $nativeFixture.Replace($witness, '')
        $caught = $false
        try { Assert-NativeCi $missing } catch { $caught = $true }
        if (-not $caught) { throw ('R264_NATIVE_CI_FAIL_OPEN ' + $witness) }
    }
    Write-Output 'R264_NATIVE_CI_NEGATIVES_PASS cases=2'
    # R260: fail closed if the native test, exception witness, CLI witness,
    # rejection witness or throw disappears, or the whole step is disabled.
    $r260Step = '      - name: R260 bounded x64 minidump and CLI differential'
    $r260Cmd = '          $dump = @(& cargo.exe test --locked --offline --test minidump_fault -- --nocapture --test-threads=1)'
    $r260Mark = 'R260_MINIDUMP_SYNTHETIC_PASS cases=9 negatives=8'
    $r260Cli = 'R260_MINIDUMP_CLI_ROUNDTRIP_PASS'
    $r260Reject = 'R260_MINIDUMP_CLI_BAD_MAGIC_REJECTED_PASS'
    $r260Throw = '            throw ''R260_MINIDUMP_CI_DIFFERENTIAL_FAILED'''
    foreach ($removed in @($r260Step, $r260Cmd, $r260Mark, $r260Cli, $r260Reject, $r260Throw)) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R260_MINIDUMP_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R260_MINIDUMP_CI_FAIL_OPEN ' + $removed) }
    }
    $r260Skipped = $nativeFixture.Replace($r260Step,
        ($r260Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $r260Skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R260_MINIDUMP_DISABLED_CI_ACCEPTED' }
    Write-Output 'R260_MINIDUMP_NATIVE_CI_NEGATIVES_PASS cases=7'
    # R262 native test step cannot be omitted, disabled, or reduced to an
    # advisory "PASS" without executing both the positive and negative paths.
    $r262Step = '      - name: R262 sparse PE image header-only native differential'
    $r262Missing = @(
        $r262Step
        '          $sparse = @(& cargo.exe test --locked --offline --test sparse_layout -- --nocapture --test-threads=1)'
        '            throw ''R262_SPARSE_NATIVE_CI_FAILED'''
        'R262_LARGE_LAYOUT_CLI_PASS'
        'R262_SPARSE_NEGATIVES_PASS cases=7'
        'R262_HEADER_ONLY_PLAN_PASS file_virtual=1073741824 header_read_limit=2048'
        'R262_REORDERED_NONOVERLAP_PASS'
        '          Write-Output ''R262_SPARSE_NATIVE_CI_PASS cases=4'''
    )
    foreach ($missing in $r262Missing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R262_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R262_SPARSE_CI_FAIL_OPEN ' + $missing) }
    }
    $disabled = $nativeFixture.Replace(
        $r262Step,
        ($r262Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R262_SPARSE_DISABLED_STEP_ACCEPTED' }
    Write-Output 'R262_SPARSE_NATIVE_CI_NEGATIVES_PASS cases=9'
    # R264: require one real, enabled native VM test and four exact witnesses.
    $r264Step = '      - name: R264 Windows sparse virtual memory ownership differential'
    $r264Missing = @(
        $r264Step
        '          $vm = @(& cargo.exe test --locked --offline --test sparse_vm -- --nocapture --test-threads=1)'
        '            throw ''R264_SPARSE_VM_NATIVE_CI_FAILED'''
        'R264_VIRTUAL_RESERVE_SELECTIVE_COMMIT_PASS reserved=201326592 committed=8192'
        'R264_PRECOMMIT_FAIL_CLOSED_PASS negatives=7'
        'R264_MALFORMED_RESERVATION_REJECTED cases=5'
        'R264_RELEASE_CYCLES_PASS cycles=32 guest_executed=0'
        '          Write-Output ''R264_SPARSE_VM_NATIVE_CI_PASS cases=4'''
    )
    foreach ($missing in $r264Missing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R264_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R264_NATIVE_CI_FAIL_OPEN ' + $missing) }
    }
    $disabled = $nativeFixture.Replace(
        $r264Step,
        ($r264Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R264_NATIVE_CI_DISABLED_ACCEPTED' }
    Write-Output 'R264_NATIVE_CI_NEGATIVES_PASS cases=9'
    # R266: intentionally corrupt each required native witness or CI control.
    $r266Step = '      - name: R266 sparse PE raw-byte Win32 read-only differential'
    $r266Missing = @(
        $r266Step
        '          $rawPages = @(& cargo.exe test --locked --offline --test sparse_raw_pages -- --nocapture --test-threads=1)'
        '            throw ''R266_NATIVE_RAW_PAGE_CI_FAILED'''
        'R266_RAW_PAGE_ORACLE_PASS reserved=201326592 committed=12288 pages=3 guest_executed=0'
        'R266_FILE_METADATA_NEGATIVES_PASS cases=5'
        'R266_PAGE_PRECOMMIT_NEGATIVES_PASS cases=7'
        'R266_PAGE_COPY_RELEASE_PASS cycles=64 guest_executed=0'
        '          Write-Output ''R266_NATIVE_RAW_PAGE_CI_PASS cases=4'''
    )
    foreach ($missing in $r266Missing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R266_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R266_NATIVE_CI_FAIL_OPEN ' + $missing) }
    }
    $disabledR266 = $nativeFixture.Replace(
        $r266Step,
        ($r266Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabledR266 } catch { $caught = $true }
    if (-not $caught) { throw 'R266_NATIVE_CI_DISABLED_ACCEPTED' }
    Write-Output 'R266_NATIVE_CI_NEGATIVES_PASS cases=9'
    # R268: mutation check includes direct native command, three independent
    # evidence markers, guard throw, success receipt and disabled-step bypass.
    $r268Step = '      - name: R268 exact PE Win64 six-argument indirect IAT differential'
    $r268Missing = @(
        $r268Step
        '          $sixArgs = @(& cargo.exe test --locked --offline --test six_arg_import -- --nocapture --test-threads=1)'
        'R268_SIX_ARG_IAT_NATIVE_PASS cases=10'
        'R268_SIX_ARG_MUTANTS_REJECTED cases=12'
        'R268_SIX_ARG_LIFETIME_PASS iterations=32'
        '            throw ''R268_SIX_ARG_NATIVE_CI_FAILED'''
        '          Write-Output ''R268_SIX_ARG_CI_PASS cases=3'''
    )
    foreach ($missing in $r268Missing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R268_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R268_NATIVE_CI_FAIL_OPEN ' + $missing) }
    }
    $disabledR268 = $nativeFixture.Replace(
        $r268Step,
        ($r268Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabledR268 } catch { $caught = $true }
    if (-not $caught) { throw 'R268_NATIVE_CI_DISABLED_ACCEPTED' }
    Write-Output 'R268_NATIVE_CI_NEGATIVES_PASS cases=8'
    # R269: a green test must not pass from a broader wildcard or
    # from a different count sharing the original numeric prefix.
    $exactR268Witness = '($sixArgs -cnotcontains ''test r268_six_win64_arguments_survive_indirect_iat_call ... R268_SIX_ARG_IAT_NATIVE_PASS cases=10'')'
    if (-not $nativeFixture.Contains($exactR268Witness)) { throw 'R269_EXACT_FIXTURE_DRIFT' }
    foreach ($weakened in @(
        '($sixArgs -cnotcontains ''test r268_six_win64_arguments_survive_indirect_iat_call ... R268_SIX_ARG_IAT_NATIVE_PASS cases=100'')',
        '(($sixArgs -join [Environment]::NewLine) -notlike ''*R268_SIX_ARG_IAT_NATIVE_PASS cases=10*'')'
    )) {
        $mutant = $nativeFixture.Replace($exactR268Witness, $weakened)
        $caught = $false
        try { Assert-NativeCi $mutant } catch {
            $caught = $_.Exception.Message -like 'R269_NATIVE_CI_EXACT_WITNESS_MISSING *'
        }
        if (-not $caught) { throw 'R269_EXACT_WITNESS_FAIL_OPEN' }
    }
    Write-Output 'R269_EXACT_WITNESS_NEGATIVES_PASS cases=2'
    # R269: exact command, three outcome markers, exit guard and disabled
    # step are all tested as independent contract-breaking mutations.
    $r269Step = '      - name: R269 fixed PE owned Win64 thread IAT differential'
    $r269Missing = @(
        $r269Step
        '          $ownedThread = @(& cargo.exe test --locked --offline --test owned_thread_import -- --nocapture --test-threads=1)'
        'R269_GUEST_IAT_OWNED_THREAD_PASS cases=4'
        'R269_GUEST_IAT_NEGATIVES_PASS cases=15'
        'R269_GUEST_IAT_THREAD_LIFETIME_PASS iterations=32'
        '            throw ''R269_OWNED_THREAD_IAT_CI_FAILED'''
        '          Write-Output ''R269_OWNED_THREAD_IAT_NATIVE_CI_PASS cases=3'''
    )
    foreach ($missing in $r269Missing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R269_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R269_NATIVE_CI_FAIL_OPEN ' + $missing) }
    }
    $disabledR269 = $nativeFixture.Replace(
        $r269Step,
        ($r269Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabledR269 } catch { $caught = $true }
    if (-not $caught) { throw 'R269_NATIVE_CI_DISABLED_ACCEPTED' }
    Write-Output 'R269_NATIVE_CI_NEGATIVES_PASS cases=8'
    # R269: native fault marker cannot become a PASS through a disabled step,
    # missing command, absent witness or removed top-level throw.
    $r269GpuStep = '      - name: R269 native GPU failure witness differential'
    $r269GpuMissing = @(
        $r269GpuStep
        '          $fault = @(& cargo.exe test --locked --offline --test r256_gpu_fence_trace r269_native_gpu_failure_cannot_hide_behind_complete_success_receipt -- --exact --nocapture --test-threads=1)'
        'R269_GPU_FAULT_WITNESS_NEGATIVES_PASS cases=10'
        '            throw ''R269_NATIVE_GPU_FAULT_CI_FAILED'''
        '          Write-Output ''R269_NATIVE_GPU_FAULT_CI_PASS'''
    )
    foreach ($missing in $r269GpuMissing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R269_GPU_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R269_NATIVE_GPU_FAULT_CI_FAIL_OPEN ' + $missing) }
    }
    $r269GpuDisabled = $nativeFixture.Replace(
        $r269GpuStep,
        ($r269GpuStep + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $r269GpuDisabled } catch { $caught = $true }
    if (-not $caught) { throw 'R269_NATIVE_GPU_FAULT_CI_DISABLED_ACCEPTED' }
    Write-Output 'R269_NATIVE_GPU_FAULT_CI_NEGATIVES_PASS cases=6'
    # R242 test-first: static native CI gates must reject PowerShell early success
    # even when the required command remains as source text in its named step.
    $r242Transfers = @(
        @{ Name = 'before-exit'; Statement = '          exit 0'; After = $false }
        @{ Name = 'nested-if'; Statement = '          if ($true) { exit 0 }'; After = $false }
        @{ Name = 'semicolon-exit'; Statement = '          $null = 1; exit 0'; After = $false }
        @{ Name = 'before-return'; Statement = '          return'; After = $false }
        @{ Name = 'nested-return'; Statement = '          if ($true) { return }'; After = $false }
        @{ Name = 'after-command'; Statement = '          exit 0'; After = $true }
        @{ Name = 'masked-if'; Statement = '          if ($LASTEXITCODE -ne 0) { exit 0 }'; After = $true }
    )
    $r242Rejected = 0
    foreach ($case in $r242Transfers) {
        $replacement = if ($case.After) { $r236Command + [Environment]::NewLine + $case.Statement } else { $case.Statement + [Environment]::NewLine + $r236Command }
        $mutant = $nativeFixture.Replace($r236Command, $replacement)
        if ($mutant -ceq $nativeFixture) { throw 'R242_NATIVE_FIXTURE_NOT_MUTATED' }
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $_.Exception.Message -like 'R242_NATIVE_SCRIPT_EARLY_SUCCESS *' }
        if (-not $caught) { throw ('R242_NATIVE_CONTROL_TRANSFER_ACCEPTED case=' + $case.Name) }
        $r242Rejected++
    }
    # Source strings containing exit/return are not PowerShell control transfers.
    $r242Safe = $nativeFixture.Replace($r236Command, ('          Write-Output ''literal exit 0 and return''' + [Environment]::NewLine + $r236Command))
    Assert-NativeCi $r242Safe
    Write-Output ('R242_NATIVE_AST_CONTROL_TRANSFER_REJECTED cases=' + $r242Rejected + ' literal_control=1')
    # R244 RED: a required command must be a top-level executable assignment.
    # Raw text and a parsed script without exit/return do not establish reachability.
    $r244Mutants = @(
        @{ Name = 'false-branch'; Code = ('          if ($false) {' + [Environment]::NewLine + $r236Command + [Environment]::NewLine + '          }') }
        @{ Name = 'inert-here-string'; Code = ("          `$unused = @'" + [Environment]::NewLine + $r236Command + [Environment]::NewLine + "          '@") }
        @{ Name = 'unused-function'; Code = ('          function NeverCalled {' + [Environment]::NewLine + $r236Command + [Environment]::NewLine + '          }') }
    )
    $r244Rejected = 0
    foreach ($case in $r244Mutants) {
        $mutant = $nativeFixture.Replace($r236Command, $case.Code)
        if ($mutant -ceq $nativeFixture) { throw 'R244_MUTANT_NOT_APPLIED' }
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $_.Exception.Message -like 'R244_NATIVE_REQUIRED_COMMAND_NOT_TOPLEVEL *' }
        if (-not $caught) { throw ('R244_NATIVE_UNREACHABLE_COMMAND_ACCEPTED case=' + $case.Name) }
        $r244Rejected++
    }
    # Control: the original fixture must retain a real top-level invocation.
    Assert-NativeCi $nativeFixture
    Write-Output ('R244_NATIVE_TOPLEVEL_COMMAND_REJECTED cases=' + $r244Rejected + ' positive=1')
    # Both controls must be rejected by Assert-NativeCi, not merely mentioned.
    $r244Marker = "              'R244_FAIL_CLOSED_DIFFERENTIAL_PASS negatives=4 positive=1',"
    $without = $nativeFixture.Replace($r244Marker, '')
    if ($without -ceq $nativeFixture) { throw 'R244_FIXTURE_MARKER_MISSING' }
    $caught = $false
    try { Assert-NativeCi $without } catch { $caught = $true }
    if (-not $caught) { throw 'R244_REMOVED_MARKER_ACCEPTED' }
    $moved = $without.Replace('      - name: Rust format',
                              ($r244Marker + [Environment]::NewLine + '      - name: Rust format'))
    $caught = $false
    try { Assert-NativeCi $moved } catch { $caught = $true }
    if (-not $caught) { throw 'R244_CROSS_STEP_MARKER_ACCEPTED' }
    Write-Output 'R244_NATIVE_CI_MARKER_NEGATIVES_PASS cases=2'
    # R246 test-first: the required native command must not be skipped by an
    # implicit loop control transfer which can exit pwsh successfully.
    $r246Cases = @(
        @{ Name = 'before-break'; Statement = '          break'; After = $false }
        @{ Name = 'before-continue'; Statement = '          continue'; After = $false }
        @{ Name = 'nested-break'; Statement = '          if ($true) { break }'; After = $false }
        @{ Name = 'nested-continue'; Statement = '          if ($true) { continue }'; After = $false }
        @{ Name = 'after-break'; Statement = '          break'; After = $true }
        @{ Name = 'after-continue'; Statement = '          continue'; After = $true }
    )
    $r246Rejected = 0
    foreach ($case in $r246Cases) {
        $replacement = if ($case.After) {
            $r236Command + [Environment]::NewLine + $case.Statement
        } else {
            $case.Statement + [Environment]::NewLine + $r236Command
        }
        $mutant = $nativeFixture.Replace($r236Command, $replacement)
        if ($mutant -ceq $nativeFixture) { throw 'R246_NATIVE_FIXTURE_NOT_MUTATED' }
        $caught = $false
        try { Assert-NativeCi $mutant } catch {
            $caught = $_.Exception.Message -like 'R246_NATIVE_SCRIPT_EARLY_TRANSFER *'
        }
        if (-not $caught) { throw ('R246_NATIVE_CONTROL_TRANSFER_ACCEPTED case=' + $case.Name) }
        $r246Rejected++
    }
    $r246Safe = $nativeFixture.Replace($r236Command, (
        '          Write-Output ''literal break continue''' + [Environment]::NewLine + $r236Command))
    Assert-NativeCi $r246Safe
    Write-Output ('R246_NATIVE_BREAK_CONTINUE_REJECTED cases=' + $r246Rejected + ' literal_control=1')
    Write-Output 'R235_CI_BINDING_NEGATIVES_PASS cases=15'
    Write-Output 'R230_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=9'
    Write-Output 'R233_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=11'
    Write-Output 'R234_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=13'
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

        '(?m)^      - name: R257 read-only external runtime observer selftest
        '(?m)^          \$probe = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r257-victory-live\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$'
        '(?m)^      - name: R264 public API-set loader first-gap differential$'
        '(?m)^          \$apiSetProbe = @\(& cargo\.exe test --locked --offline --test import_contracts r264_ -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R263 bounded first-gap host export name differential$'
        '(?m)^          \$hostProbe = @\(& cargo\.exe test --locked --offline --test import_contracts r26 -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R261 bounded live DXGI telemetry differential$'
        '(?m)^          \$live = @\(& cargo\.exe test --locked --offline --test r256_gpu_fence_trace r261_ -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R262 sparse PE image header-only native differential$'
        '(?m)^          \$sparse = @\(& cargo\.exe test --locked --offline --test sparse_layout -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R264 Windows sparse virtual memory ownership differential$'
        '(?m)^          \$vm = @\(& cargo\.exe test --locked --offline --test sparse_vm -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R266 sparse PE raw-byte Win32 read-only differential$'
        '(?m)^          \$rawPages = @\(& cargo\.exe test --locked --offline --test sparse_raw_pages -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R268 exact PE Win64 six-argument indirect IAT differential$'
        '(?m)^          \$sixArgs = @\(& cargo\.exe test --locked --offline --test six_arg_import -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R269 fixed PE owned Win64 thread IAT differential$'
        '(?m)^          \$ownedThread = @\(& cargo\.exe test --locked --offline --test owned_thread_import -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R269 native GPU failure witness differential$'
        '(?m)^          \$fault = @\(& cargo\.exe test --locked --offline --test r256_gpu_fence_trace r269_native_gpu_failure_cannot_hide_behind_complete_success_receipt -- --exact --nocapture --test-threads=1\)$'
        '(?m)^      - name: R258 bounded WER fail-fast signature differential$'
        '(?m)^      - name: R260 bounded x64 minidump and CLI differential$'
        '(?m)^          \$wer = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r258-wer-crash\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$'
        '(?m)^      - name: R255 source-bound import contract audit differential$'
        '(?m)^          \$audit = @\(& cargo\.exe test --locked --offline --test import_contracts -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R255 first-uncovered import-coordinate differential$'
        '(?m)^          \$uncovered = @\(& cargo\.exe test --locked --offline --test import_symbols r255_first_non_candidate_location_is_redacted_and_never_admits_guest_code -- --exact --nocapture --test-threads=1\)$'
        '(?m)^      - name: R253 first-hop redacted import coverage differential$'
        '(?m)^          \$firstHop = @\(& cargo\.exe test --locked --offline --test import_symbols r253_first_hop_coverage_is_redacted_and_never_admits_guest_execution -- --exact --nocapture --test-threads=1\)$'
        '(?m)^      - name: R250 native Win64 virtual unwind and SDK layout oracle$',
        '(?m)^          \$layout = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r250-win64-context-layout\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$',
        '(?m)^          \$native = @\(& cargo\.exe test --locked --offline --test import_bridge r250_cli_reconstructs_native_prolog_body_and_epilog -- --nocapture --test-threads=1\)$',
        '(?m)^  windows-native:$',
        '(?m)^    needs: publication-policy$'
        '(?m)^    runs-on: windows-2022$'
        '(?m)^      - name: Exact native source identity$'
        '(?m)^      - name: Rust format$'
        '(?m)^      - name: Strict Rust Clippy$'
        '(?m)^      - name: Native Rust regression tests$'
        '(?m)^      - name: Cross-format Git blob SHA-1 and SHA-256$'
        '(?m)^      - name: Native executable build$'
        '(?m)^      - name: R285 source-bound native metadata CLI admission$'
        '(?m)^          \$coverage = @\(& \$exe coverage \$exe\)$'
        '(?m)^          \$triage = @\(& \$exe triage \$exe\)$'
        '(?m)^          Write-Output ''R285_NATIVE_CLI_SOURCE_BOUNDARY_PASS positives=2 negatives=1''$'
        '(?m)^      - name: R288 fail-closed owner admission mutation negative$'
        '(?m)^          pwsh -NoProfile -NonInteractive -File \./tests/r288-owner-title-admission\.ps1$'
        '(?m)^          if \(\$LASTEXITCODE -ne 0\) \{ throw ''R288_OWNER_ADMISSION_MUTATION_FAILED'' \}$'
        '(?m)^          Write-Output ''R288_OWNER_ADMISSION_MUTATION_CI_PASS''$'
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
        '(?m)^          \$budgetResults = @\(& cargo\.exe test --locked --offline --test work_budget -- --nocapture --test-threads=1\)$',
        '(?m)^      - name: R236 native DXGI budget ABI selftest$',
        '(?m)^          \$observedDxgi = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r236-dxgi-budget\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$',
        '(?m)^      - name: R237 changing DXGI budget admission differential$',
        '(?m)^          \$dynamicResults = @\(& cargo\.exe test --locked --offline --test dxgi_admission -- --nocapture --test-threads=1\)$',
        '(?m)^      - name: R240 native D3D12 copy fence selftest$',
        '(?m)^          \$d3d12Results = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r240-d3d12-lifetime\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$',
        '(?m)^      - name: R271 DXIL source-keyed precompile cache differential$',
        '(?m)^          \$cacheResults = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r271-precompile-cache\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$',
        '(?m)^      - name: R259 native DXIL compute selftest$',
        '(?m)^          \$computeResults = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r259-dxil-compute\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$'
    )
    foreach ($pattern in $required) {
        if ($nativeJob.Value -cnotmatch $pattern) { throw ('R211_NATIVE_CI_INCOMPLETE ' + $pattern) }
    }
    # The four cargo gates must run the exact commands, not an inert step name.
    foreach ($gate in @(
        @{ Name = 'Rust format'; Run = 'cargo fmt --all -- --check' }
        @{ Name = 'Strict Rust Clippy'; Run = 'cargo clippy --workspace --all-targets --locked -- -D warnings' }
        @{ Name = 'Native Rust regression tests'; Run = 'cargo test --workspace --locked -- --test-threads=1' }
        @{ Name = 'Native executable build'; Run = 'cargo build --workspace --locked' }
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
        @{ Name = 'R236 native DXGI budget ABI selftest'; Run = '          $observedDxgi = @(& pwsh -NoProfile -NonInteractive -File ./tests/r236-dxgi-budget.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R237 changing DXGI budget admission differential'; Run = '          $dynamicResults = @(& cargo.exe test --locked --offline --test dxgi_admission -- --nocapture --test-threads=1)' }
        @{ Name = 'R240 native D3D12 copy fence selftest'; Run = '          $d3d12Results = @(& pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R271 DXIL source-keyed precompile cache differential'; Run = '          $cacheResults = @(& pwsh -NoProfile -NonInteractive -File ./tests/r271-precompile-cache.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R259 native DXIL compute selftest'; Run = '          $computeResults = @(& pwsh -NoProfile -NonInteractive -File ./tests/r259-dxil-compute.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R250 native Win64 virtual unwind and SDK layout oracle'; Run = '          $layout = @(& pwsh -NoProfile -NonInteractive -File ./tests/r250-win64-context-layout.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R250 native Win64 virtual unwind and SDK layout oracle'; Run = '          $native = @(& cargo.exe test --locked --offline --test import_bridge r250_cli_reconstructs_native_prolog_body_and_epilog -- --nocapture --test-threads=1)' }
        @{ Name = 'R253 first-hop redacted import coverage differential'; Run = '          $firstHop = @(& cargo.exe test --locked --offline --test import_symbols r253_first_hop_coverage_is_redacted_and_never_admits_guest_execution -- --exact --nocapture --test-threads=1)' }
        @{ Name = 'R255 first-uncovered import-coordinate differential'; Run = '          $uncovered = @(& cargo.exe test --locked --offline --test import_symbols r255_first_non_candidate_location_is_redacted_and_never_admits_guest_code -- --exact --nocapture --test-threads=1)' }
        @{ Name = 'R255 source-bound import contract audit differential'; Run = '          $audit = @(& cargo.exe test --locked --offline --test import_contracts -- --nocapture --test-threads=1)' }
        @{ Name = 'R257 read-only external runtime observer selftest'; Run = '          $probe = @(& pwsh -NoProfile -NonInteractive -File ./tests/r257-victory-live.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R264 public API-set loader first-gap differential'; Run = '          $apiSetProbe = @(& cargo.exe test --locked --offline --test import_contracts r264_ -- --nocapture --test-threads=1)' }
        @{ Name = 'R263 bounded first-gap host export name differential'; Run = '          $hostProbe = @(& cargo.exe test --locked --offline --test import_contracts r26 -- --nocapture --test-threads=1)' }
        @{ Name = 'R261 bounded live DXGI telemetry differential'; Run = '          $live = @(& cargo.exe test --locked --offline --test r256_gpu_fence_trace r261_ -- --nocapture --test-threads=1)' }
        @{ Name = 'R262 sparse PE image header-only native differential'; Run = '          $sparse = @(& cargo.exe test --locked --offline --test sparse_layout -- --nocapture --test-threads=1)' }
        @{ Name = 'R264 Windows sparse virtual memory ownership differential'; Run = '          $vm = @(& cargo.exe test --locked --offline --test sparse_vm -- --nocapture --test-threads=1)' }
        @{ Name = 'R266 sparse PE raw-byte Win32 read-only differential'; Run = '          $rawPages = @(& cargo.exe test --locked --offline --test sparse_raw_pages -- --nocapture --test-threads=1)' }
        @{ Name = 'R268 exact PE Win64 six-argument indirect IAT differential'; Run = '          $sixArgs = @(& cargo.exe test --locked --offline --test six_arg_import -- --nocapture --test-threads=1)' }
        @{ Name = 'R269 fixed PE owned Win64 thread IAT differential'; Run = '          $ownedThread = @(& cargo.exe test --locked --offline --test owned_thread_import -- --nocapture --test-threads=1)' }
        @{ Name = 'R269 native GPU failure witness differential'; Run = '          $fault = @(& cargo.exe test --locked --offline --test r256_gpu_fence_trace r269_native_gpu_failure_cannot_hide_behind_complete_success_receipt -- --exact --nocapture --test-threads=1)' }
        @{ Name = 'R258 bounded WER fail-fast signature differential'; Run = '          $wer = @(& pwsh -NoProfile -NonInteractive -File ./tests/r258-wer-crash.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R260 bounded x64 minidump and CLI differential'; Run = '          $dump = @(& cargo.exe test --locked --offline --test minidump_fault -- --nocapture --test-threads=1)' }
    )) {
        $stepPattern = '(?ms)^      - name: ' + [regex]::Escape($gate.Name) + '\n.*?(?=^      - name:|\z)'
        $step = [regex]::Match($nativeJob.Value, $stepPattern)
        $runPattern = '(?m)^      - name: ' + [regex]::Escape($gate.Name) + '\n        shell: pwsh\n        run: \|\n          \$ErrorActionPreference = ''Stop''$'
        $commandPattern = '(?m)^' + [regex]::Escape($gate.Run) + '$'
        if (-not $step.Success -or $step.Value -cnotmatch $runPattern -or $step.Value -cnotmatch $commandPattern) {
            throw ('R235_NATIVE_STEP_COMMAND_MISPLACED ' + $gate.Name)
        }
        # R242: parse the actual PowerShell run block, not YAML text. A required
        # command being present does not imply it will execute before an exit.
        $marker = "        run: |`n"
        $markerAt = $step.Value.IndexOf($marker, [StringComparison]::Ordinal)
        if ($markerAt -lt 0) { throw ('R242_NATIVE_RUN_BLOCK_MISSING ' + $gate.Name) }
        $payload = $step.Value.Substring($markerAt + $marker.Length)
        $body = [System.Collections.Generic.List[string]]::new()
        foreach ($line in ($payload -split "`n")) {
            if ($line.StartsWith('          ')) {
                [void]$body.Add($line.Substring(10))
            } elseif ([string]::IsNullOrWhiteSpace($line)) {
                [void]$body.Add('')
            } else {
                break # A dedented YAML comment or next property ends the script.
            }
        }
        $tokens = $null
        $parseErrors = $null
        $scriptAst = [System.Management.Automation.Language.Parser]::ParseInput(
            ($body -join "`n"), [ref]$tokens, [ref]$parseErrors)
        if (@($parseErrors).Count -ne 0) {
            throw ('R242_NATIVE_RUN_SCRIPT_UNPARSEABLE ' + $gate.Name + ' reason=' +
                   (@($parseErrors | ForEach-Object { $_.Message }) -join ' | '))
        }
        $transfers = @($scriptAst.FindAll({
            param($node)
            ($node -is [System.Management.Automation.Language.ExitStatementAst]) -or
            ($node -is [System.Management.Automation.Language.ReturnStatementAst])
        }, $true))
        if ($transfers.Count -ne 0) {
            throw ('R242_NATIVE_SCRIPT_EARLY_SUCCESS ' + $gate.Name +
                   ' line=' + $transfers[0].Extent.StartLineNumber)
        }
        # R246: bare break/continue may end a PowerShell step with exit 0.
        # Reject such control transfers, including nested scriptblocks, in
        # these required native CI steps before checking direct command shape.
        $earlyTransfers = @($scriptAst.FindAll({
            param($node)
            ($node -is [System.Management.Automation.Language.BreakStatementAst]) -or
            ($node -is [System.Management.Automation.Language.ContinueStatementAst])
        }, $true))
        if ($earlyTransfers.Count -ne 0) {
            throw ('R246_NATIVE_SCRIPT_EARLY_TRANSFER ' + $gate.Name +
                   ' line=' + $earlyTransfers[0].Extent.StartLineNumber)
        }
        # R271: a top-level native exit + four exact test witnesses must
        # fail closed before reporting a shader precompile success.
        if ($gate.Name -ceq 'R271 DXIL source-keyed precompile cache differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                $_.Extent.Text.Contains('R271_PRECOMPILE_NATIVE_CI_FAILED')
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R271_PRECOMPILE_NATIVE_CI_FAILED')) {
                throw 'R271_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            foreach ($token in @('$LASTEXITCODE', '$cacheResults', '-cnotcontains',
                'R271_DXIL_PRECOMPILE_HIT_MISS_PASS cases=2',
                'R271_DXIL_PRECOMPILE_NO_REWRITE_PASS',
                'R271_DXIL_PRECOMPILE_INVALIDATION_PASS cases=3',
                'R271_DXIL_PRECOMPILE_NEGATIVES_PASS cases=4',
                'R272_SOURCE_PREPROCESSOR_NEGATIVES_PASS cases=2',
                'R279_DXIL_FORGED_DIGEST_MAGIC_NEGATIVE_PASS cases=1',
                'R280_DXBC_CONTAINER_SIZE_NEGATIVE_PASS cases=1',
                'R284_DXBC_PART_BOUNDS_NEGATIVES_PASS cases=2',
                'R285_DXBC_PART_SPAN_NEGATIVES_PASS cases=2',
                'R271_OWNED_TEST_SCRATCH_CLEANED')) {
                if (-not $condition.Contains($token)) {
                    throw ('R271_NATIVE_CI_GUARD_MISSING ' + $token)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R271_PRECOMPILE_NATIVE_CI_PASS'$") {
                throw 'R271_NATIVE_CI_SUCCESS_WITNESS_MISSING'
            }
        }
        # R244: a matching YAML source line is not an executable command.
        # The invocation must be one direct statement of this step's script.
        # Reject unreachable if/function bodies and text inside here-strings.
        $directCalls = @($scriptAst.EndBlock.Statements | Where-Object {
            ($_ -is [System.Management.Automation.Language.AssignmentStatementAst]) -and
            ($_.Extent.Text.Trim() -ceq $gate.Run.Trim())
        })
        if ($directCalls.Count -ne 1) {
            throw ('R244_NATIVE_REQUIRED_COMMAND_NOT_TOPLEVEL ' + $gate.Name)
        }
        if ($gate.Name -ceq 'R253 first-hop redacted import coverage differential') {
            $marker = 'R253_FIRST_HOP_REDACTED_CANDIDATE_PASS positives=1 negatives=2'
            $conditions = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains($marker))
            })
            if ($conditions.Count -ne 1 -or
                -not $conditions[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -or
                -not $conditions[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -or
                $conditions[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $conditions[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $conditions[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R253_NATIVE_FIRST_HOP_ORACLE_FAILED')) {
                throw 'R253_NATIVE_WITNESS_NOT_FAIL_CLOSED'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R253_FIRST_HOP_NATIVE_CI_PASS'$") {
                throw 'R253_NATIVE_SUCCESS_MARKER_MISSING'
            }
        }
        # R257 external process observer: CI must execute synthetic tests.
        # Missing child test or its witness is a failure, not advisory output.
        if ($gate.Name -ceq 'R257 read-only external runtime observer selftest') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R257_OBSERVER_CI_SELFTEST_FAILED'))
            })
            if ($guards.Count -ne 1 -or
                $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                -not ($guards[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('$probe') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R257_NATIVE_OBSERVER_CONTRACT_PASS cases=5')) -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R257_OBSERVER_CI_NOT_FAIL_CLOSED'
            }
        }
        if ($gate.Name -ceq 'R255 first-uncovered import-coordinate differential') {
            $marker = 'R255_FIRST_NON_CANDIDATE_DIFFERENTIAL_PASS cases=5'
            $conditions = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains($marker))
            })
            if ($conditions.Count -ne 1 -or
                -not $conditions[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -or
                -not $conditions[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -or
                $conditions[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $conditions[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $conditions[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R255_NATIVE_FIRST_DIFFERENCE_FAILED')) {
                throw 'R255_NATIVE_WITNESS_NOT_FAIL_CLOSED'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R255_FIRST_UNCOVERED_NATIVE_CI_PASS'$") {
                throw 'R255_NATIVE_SUCCESS_MARKER_MISSING'
            }
        }
        # R258: WER parser uses synthetic input only. Require a checked,
        # top-level child-process exit and the exact bounded report witness.
        if ($gate.Name -ceq 'R258 bounded WER fail-fast signature differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R258_WER_CI_DIFFERENTIAL_FAILED'))
            })
            if ($guards.Count -ne 1 -or
                $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                -not ($guards[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('$wer') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R258_NATIVE_WER_CONTRACT_PASS cases=9')) -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R258_WER_NATIVE_CI_NOT_FAIL_CLOSED'
            }
        }
        # R261: the actual native Rust test must emit two assertions and
        # its failure must be a top-level throw, not advisory stdout.
        if ($gate.Name -ceq 'R261 bounded live DXGI telemetry differential') {
            $conditions = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R261_GPU_LIVE_CI_FAILED'))
            })
            if ($conditions.Count -ne 1 -or
                $conditions[0].Clauses.Count -ne 1 -or
                $null -ne $conditions[0].ElseClause -or
                -not ($conditions[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -and
                      $conditions[0].Clauses[0].Item1.Extent.Text.Contains('$live') -and
                      $conditions[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $conditions[0].Clauses[0].Item1.Extent.Text.Contains('R261_LIVE_DXGI_FIELDS_REJECTED cases=4') -and
                      $conditions[0].Clauses[0].Item1.Extent.Text.Contains('R261_LIVE_OVERBUDGET_ALLOWED cases=1')) -or
                $conditions[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $conditions[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R261_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R261_GPU_LIVE_NATIVE_CI_PASS'$") {
                throw 'R261_NATIVE_SUCCESS_MARKER_MISSING'
            }
        }
        # R264: public API-set lookup is advisory only. Require actual native
        # execution, exact witnesses and a top-level fail-closed throw.
        if ($gate.Name -ceq 'R264 public API-set loader first-gap differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R264_APISET_NATIVE_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R264_APISET_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            foreach ($requiredToken in @('$LASTEXITCODE', '$apiSetProbe', '-notlike',
                'R264_SINGLE_SCAN_FIRST_GAP_PASS',
                'R264_APISET_LOADER_NAME_ONLY_PASS',
                'R264_V110_PUBLIC_APISET_LOADER_PASS',
                'R264_APISET_CASE_MODULE_ORDINAL_NEGATIVES_PASS cases=4',
                'R264_CORRUPT_IAT_NO_PARTIAL_OBSERVATION_PASS')) {
                if (-not $condition.Contains($requiredToken)) {
                    throw ('R264_APISET_NATIVE_CI_GUARD_MISSING ' + $requiredToken)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R264_APISET_NATIVE_CI_PASS'$") {
                throw 'R264_APISET_NATIVE_CI_SUCCESS_MARKER_MISSING'
            }
        }
        # R263: required native host-name probe must actually execute, fail on
        # child nonzero or any missing positive/negative witness, and throw.
        if ($gate.Name -ceq 'R263 bounded first-gap host export name differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R263_HOST_NAME_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R263_NATIVE_HOST_NAME_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            foreach ($requiredToken in @('$LASTEXITCODE', '$hostProbe', '-notlike',
                'R263_PUBLIC_HOST_NAME_ONLY_PASS',
                'R263_WRONG_CASE_MODULE_ORDINAL_REJECTED cases=3',
                'R263_LATE_CORRUPT_IAT_NO_RECEIPT_PASS',
                'R264_SINGLE_VALIDATED_IMPORT_PASS',
                'R264_LATE_INVALID_IAT_NO_ADVISORY_PASS')) {
                if (-not $condition.Contains($requiredToken)) {
                    throw ('R263_NATIVE_HOST_NAME_GUARD_MISSING ' + $requiredToken)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R263_FIRST_GAP_HOST_NAME_CI_PASS'$") {
                throw 'R263_NATIVE_HOST_NAME_SUCCESS_MARKER_MISSING'
            }
        }
        # R260: checked native x64 synthetic dump/CLI test must execute.
        # Validate an enabled top-level native child exit and all three
        # independent witness markers; YAML text alone is insufficient.
        if ($gate.Name -ceq 'R260 bounded x64 minidump and CLI differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R260_MINIDUMP_CI_DIFFERENTIAL_FAILED'))
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R260_MINIDUMP_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            foreach ($requiredMarker in @('$LASTEXITCODE', '$dump', '-notlike',
                'R260_MINIDUMP_SYNTHETIC_PASS cases=9 negatives=8',
                'R260_MINIDUMP_CLI_ROUNDTRIP_PASS',
                'R260_MINIDUMP_CLI_BAD_MAGIC_REJECTED_PASS')) {
                if (-not $condition.Contains($requiredMarker)) {
                    throw ('R260_MINIDUMP_NATIVE_GUARD_MISSING ' + $requiredMarker)
                }
            }
        }
        # R266: source-bind native raw-page materialization to four exact
        # hardware-executed witnesses and a top-level failure guard.
        if ($gate.Name -ceq 'R266 sparse PE raw-byte Win32 read-only differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R266_NATIVE_RAW_PAGE_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or
                $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                -not ($guards[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('$rawPages') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R266_RAW_PAGE_ORACLE_PASS reserved=201326592 committed=12288 pages=3 guest_executed=0') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R266_FILE_METADATA_NEGATIVES_PASS cases=5') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R266_PAGE_PRECOMMIT_NEGATIVES_PASS cases=7') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R266_PAGE_COPY_RELEASE_PASS cycles=64 guest_executed=0')) -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R266_NATIVE_RAW_PAGE_CI_FAILED')) {
                throw 'R266_NATIVE_RAW_PAGE_CI_NOT_FAIL_CLOSED'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R266_NATIVE_RAW_PAGE_CI_PASS cases=4'$") {
                throw 'R266_NATIVE_RAW_PAGE_CI_WITNESS_MISSING'
            }
        }
        # R268: machine-code Win64 six-argument native execution must be
        # top-level, exit-checked and bound to all three independent witnesses.
        if ($gate.Name -ceq 'R268 exact PE Win64 six-argument indirect IAT differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R268_SIX_ARG_NATIVE_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R268_SIX_ARG_NATIVE_CI_FAILED')) {
                throw 'R268_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            # Exact harness lines, not wildcard substrings: cases=100 must
            # never satisfy a cases=10 witness on a green cargo invocation.
            foreach ($requiredMarker in @(
                '$LASTEXITCODE -ne 0',
                '($sixArgs -cnotcontains ''test r268_six_win64_arguments_survive_indirect_iat_call ... R268_SIX_ARG_IAT_NATIVE_PASS cases=10'')',
                '($sixArgs -cnotcontains ''test r268_nonallowlisted_machine_and_import_mutations_are_rejected ... R268_SIX_ARG_MUTANTS_REJECTED cases=12'')',
                '($sixArgs -cnotcontains ''test r268_repeat_native_wx_iat_and_unwind_lifetimes ... R268_SIX_ARG_LIFETIME_PASS iterations=32'')'
            )) {
                if (-not $condition.Contains($requiredMarker)) {
                    throw ('R269_NATIVE_CI_EXACT_WITNESS_MISSING ' + $requiredMarker)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R268_SIX_ARG_CI_PASS cases=3'$") {
                throw 'R268_NATIVE_CI_SUCCESS_MARKER_MISSING'
            }
        }
        # R269: enforce exit and all three witnesses on the same top-level
        # failing branch, not merely a positive marker in a log comment.
        if ($gate.Name -ceq 'R269 fixed PE owned Win64 thread IAT differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R269_OWNED_THREAD_IAT_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R269_OWNED_THREAD_IAT_CI_FAILED')) {
                throw 'R269_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            foreach ($marker in @(
                '$LASTEXITCODE', '$ownedThread', '-notlike',
                'R269_GUEST_IAT_OWNED_THREAD_PASS cases=4',
                'R269_GUEST_IAT_NEGATIVES_PASS cases=15',
                'R269_GUEST_IAT_THREAD_LIFETIME_PASS iterations=32'
            )) {
                if (-not $condition.Contains($marker)) {
                    throw ('R269_NATIVE_CI_REQUIRED_MARKER_MISSING ' + $marker)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R269_OWNED_THREAD_IAT_NATIVE_CI_PASS cases=3'$") {
                throw 'R269_NATIVE_CI_SUCCESS_MARKER_MISSING'
            }
        }
        # R269: native GPU fault evidence must be a top-level, fail-closed
        # test with an exit check and its exact negative witness.
        if ($gate.Name -ceq 'R269 native GPU failure witness differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R269_NATIVE_GPU_FAULT_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R269_NATIVE_GPU_FAULT_CI_FAILED')) {
                throw 'R269_NATIVE_GPU_FAULT_CI_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            foreach ($token in @('$LASTEXITCODE', '$fault', '-notlike',
                'R269_GPU_FAULT_WITNESS_NEGATIVES_PASS cases=10')) {
                if (-not $condition.Contains($token)) {
                    throw ('R269_GPU_FAULT_CI_GUARD_MISSING ' + $token)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R269_NATIVE_GPU_FAULT_CI_PASS'$") {
                throw 'R269_GPU_FAULT_CI_WITNESS_MISSING'
            }
        }
        # R264: source-bind all four native OS page-state witnesses to an
        # actual top-level guard that throws on native failure or missing output.
        if ($gate.Name -ceq 'R264 Windows sparse virtual memory ownership differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R264_SPARSE_VM_NATIVE_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or
                $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                -not ($guards[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('$vm') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R264_VIRTUAL_RESERVE_SELECTIVE_COMMIT_PASS reserved=201326592 committed=8192') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R264_PRECOMMIT_FAIL_CLOSED_PASS negatives=7') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R264_MALFORMED_RESERVATION_REJECTED cases=5') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R264_RELEASE_CYCLES_PASS cycles=32 guest_executed=0')) -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R264_SPARSE_VM_NATIVE_CI_FAILED')) {
                throw 'R264_SPARSE_VM_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R264_SPARSE_VM_NATIVE_CI_PASS cases=4'$") {
                throw 'R264_SPARSE_VM_SUCCESS_MARKER_MISSING'
            }
        }
        # R262: the native Rust executable test must run and report four
        # unique observations before a source-bound CI success witness.
        if ($gate.Name -ceq 'R262 sparse PE image header-only native differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R262_SPARSE_NATIVE_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or
                $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                -not ($guards[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('$sparse') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R262_LARGE_LAYOUT_CLI_PASS') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R262_SPARSE_NEGATIVES_PASS cases=7') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R262_HEADER_ONLY_PLAN_PASS file_virtual=1073741824 header_read_limit=2048') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R262_REORDERED_NONOVERLAP_PASS')) -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R262_SPARSE_NATIVE_CI_FAILED')) {
                throw 'R262_SPARSE_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R262_SPARSE_NATIVE_CI_PASS cases=4'$") {
                throw 'R262_SPARSE_SUCCESS_MARKER_MISSING'
            }
        }
        # R255: audit witnesses must come from one directly executed test,
        # with nonzero native exit or absent result causing a top-level throw.
        if ($gate.Name -ceq 'R255 source-bound import contract audit differential') {
            $r255Markers = @(
                'R253_CONTRACT_FIRST_GAP_CLI_PASS'
                'R253_LATE_INVALID_ORDINAL_NO_PARTIAL_RECEIPT_PASS'
                'R253_DLL_CASE_AND_SYMBOL_CASE_DIFFERENTIAL_PASS'
                'R253_MALFORMED_IAT_NO_PARTIAL_RECEIPT_PASS'
                'R253_SHARED_PARSER_DIFFERENTIAL_PASS positives=2 negatives=2'
                'R256_APISET_BOOST_FIRST_IMPORT_PASS'
                'R256_APISET_CASE_VERSION_DIFFERENTIAL_PASS'
                'R256_ALL_KNOWN_APISET_STILL_NO_BOOT_PASS'
                'R256_APISET_ORDINAL_NO_INFERRED_NAME_PASS'
                'R256_APISET_LATE_INVALID_NO_PARTIAL_REPORT_PASS'
                'R257_APISET_PID_TID_SHARED_FIRST_HOP_PASS'
                'R257_APISET_PID_TID_NEGATIVES_PASS'
            )
            $assignments = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.AssignmentStatementAst]) -and
                ($_.Left.Extent.Text -ceq '$r255ExpectedMarkers')
            })
            if ($assignments.Count -ne 1) { throw 'R255_MARKER_SET_NOT_TOPLEVEL' }
            foreach ($marker in $r255Markers) {
                if (-not $assignments[0].Extent.Text.Contains("'" + $marker + "'")) {
                    throw ('R255_REQUIRED_MARKER_MISSING ' + $marker)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R256_APISET_TYPED_CONTRACT_CI_PASS cases=5'$") {
                throw 'R256_NATIVE_SUCCESS_MARKER_MISSING'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R257_APISET_PID_TID_CI_PASS cases=2'$") {
                throw 'R257_NATIVE_SUCCESS_MARKER_MISSING'
            }
            $nativeExit = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R255_IMPORT_CONTRACT_NATIVE_TEST_FAILED'))
            })
            if ($nativeExit.Count -ne 1 -or
                $nativeExit[0].Clauses.Count -ne 1 -or
                $null -ne $nativeExit[0].ElseClause -or
                $nativeExit[0].Clauses[0].Item1.Extent.Text -cnotmatch '\$LASTEXITCODE\s+-ne\s+0' -or
                $nativeExit[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $nativeExit[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R255_NATIVE_EXIT_NOT_FAIL_CLOSED'
            }
            $loops = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.ForEachStatementAst]) -and
                ($_.Extent.Text.Contains('foreach ($marker in $r255ExpectedMarkers)'))
            })
            if ($loops.Count -ne 1 -or $loops[0].Body.Statements.Count -ne 1 -or
                $loops[0].Body.Statements[0] -isnot [System.Management.Automation.Language.IfStatementAst]) {
                throw 'R255_MARKER_LOOP_NOT_TOPLEVEL'
            }
            $markerIf = $loops[0].Body.Statements[0]
            if ($markerIf.Clauses.Count -ne 1 -or
                $null -ne $markerIf.ElseClause -or
                -not ($markerIf.Clauses[0].Item1.Extent.Text.Contains('$audit') -and
                      $markerIf.Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $markerIf.Clauses[0].Item1.Extent.Text.Contains('$marker')) -or
                $markerIf.Clauses[0].Item2.Statements.Count -ne 1 -or
                $markerIf.Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $markerIf.Clauses[0].Item2.Statements[0].Extent.Text.Contains('R255_IMPORT_CONTRACT_WITNESS_MISSING')) {
                throw 'R255_MARKER_MISSING_NOT_FAIL_CLOSED'
            }
        }
        # R252: the R250 marker check must run at the top level of the
        # exact R234 native Windows step, after the real integration command.
        if ($gate.Name -ceq 'R234 fixed Win64 synthetic IAT callback differential') {
            $r250Markers = @(
                'R250_TWO_IMPORT_WIN64_ABI_PASS cases=6'
                'R250_TWO_IMPORT_MUTANTS_REJECTED cases=15'
                'R250_CLI_TWO_IMPORT_PASS positives=6 negatives=5'
                'R250_WIN32_HOST_IAT_NATIVE_PASS'
                'R250_HOST_IMPORT_MUTANTS_REJECTED cases=8'
                'R250_WIN32_HOST_IAT_CLI_PASS positives=1 negatives=2'
                'R250_NAMED_PID_HOST_ABI_PASS cases=6 negatives=8'
                'R250_CLI_PID_HOST_IAT_PASS positives=4 negatives=4'
            )
            $assignments = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.AssignmentStatementAst]) -and
                ($_.Left.Extent.Text -ceq '$r250ExpectedMarkers')
            })
            if ($assignments.Count -ne 1) {
                throw 'R252_R250_MARKER_ASSIGNMENT_NOT_TOPLEVEL'
            }
            foreach ($marker in $r250Markers) {
                if (-not $assignments[0].Extent.Text.Contains("'" + $marker + "'")) {
                    throw ('R252_R250_MARKER_MISSING ' + $marker)
                }
            }
            $loops = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.ForEachStatementAst]) -and
                ($_.Extent.Text.Contains('foreach ($marker in $r250ExpectedMarkers)')) -and
                ($_.Extent.Text.Contains('$bridgeResults')) -and
                ($_.Extent.Text.Contains('R250_REQUIRED_MARKER_MISSING'))
            })
            if ($loops.Count -ne 1) {
                throw 'R252_R250_ASSERTION_NOT_TOPLEVEL'
            }
            $loopBody = @($loops[0].Body.Statements)
            if ($loopBody.Count -ne 1 -or
                $loopBody[0] -isnot [System.Management.Automation.Language.IfStatementAst]) {
                throw 'R252_R250_IF_CHECK_NOT_DIRECT'
            }
            $ifAst = $loopBody[0]
            if ($ifAst.Clauses.Count -ne 1 -or $null -ne $ifAst.ElseClause) {
                throw 'R252_R250_IF_BRANCH_CHANGED'
            }
            $condition = $ifAst.Clauses[0].Item1.Extent.Text
            if (-not ($condition.Contains('$bridgeResults') -and
                      $condition.Contains('-notlike') -and
                      $condition.Contains('$marker'))) {
                throw 'R252_R250_CONDITION_CHANGED'
            }
            $ifBody = @($ifAst.Clauses[0].Item2.Statements)
            if ($ifBody.Count -ne 1 -or
                $ifBody[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $ifBody[0].Extent.Text.Contains('R250_REQUIRED_MARKER_MISSING')) {
                throw 'R252_R250_THROW_MISSING'
            }

            # R259: two new native execution witnesses must be produced by
            # the direct R234 bridge command and asserted in its own script.
            $r259Required = @(
                'R259_APISET_NATIVE_TWO_IMPORT_PASS'
                'R259_APISET_NEGATIVE_PASS mutants=7 oversized=1'
                'R259_APISET_LIFETIMES_PASS serial=256 parallel=256'
            )
            $r259Sets = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.AssignmentStatementAst]) -and
                ($_.Left.Extent.Text -ceq '$r259ExpectedMarkers')
            })
            if ($r259Sets.Count -ne 1) { throw 'R259_MARKER_ASSIGNMENT_NOT_TOPLEVEL' }
            foreach ($marker in $r259Required) {
                if (-not $r259Sets[0].Extent.Text.Contains("'" + $marker + "'")) {
                    throw ('R259_REQUIRED_MARKER_NOT_IN_SET ' + $marker)
                }
            }
            $r259Loops = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.ForEachStatementAst]) -and
                ($_.Extent.Text.Contains('foreach ($marker in $r259ExpectedMarkers)'))
            })
            if ($r259Loops.Count -ne 1 -or
                $r259Loops[0].Body.Statements.Count -ne 1 -or
                $r259Loops[0].Body.Statements[0] -isnot [System.Management.Automation.Language.IfStatementAst]) {
                throw 'R259_REQUIRED_LOOP_NOT_TOPLEVEL'
            }
            $r259If = $r259Loops[0].Body.Statements[0]
            if ($r259If.Clauses.Count -ne 1 -or $null -ne $r259If.ElseClause -or
                -not ($r259If.Clauses[0].Item1.Extent.Text.Contains('$bridgeResults') -and
                      $r259If.Clauses[0].Item1.Extent.Text.Contains('$marker') -and
                      $r259If.Clauses[0].Item1.Extent.Text.Contains('-notlike')) -or
                $r259If.Clauses[0].Item2.Statements.Count -ne 1 -or
                $r259If.Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $r259If.Clauses[0].Item2.Statements[0].Extent.Text.Contains('R259_REQUIRED_MARKER_MISSING')) {
                throw 'R259_MARKER_GATE_NOT_FAIL_CLOSED'
            }
            $r259Success = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_.Extent.Text.Trim() -ceq "Write-Output 'R259_APISET_NATIVE_CI_PASS cases=3'")
            })
            if ($r259Success.Count -ne 1) { throw 'R259_SUCCESS_WITNESS_NOT_TOPLEVEL' }
        }
    }
    # R244 must be checked in the same enabled R240 native compile/run step.
    $fenceStep = [regex]::Match($nativeJob.Value, '(?ms)^      - name: R240 native D3D12 copy fence selftest\n.*?(?=^      - name:|\z)')
    $fenceMarker = '              ''R244_FAIL_CLOSED_DIFFERENTIAL_PASS negatives=4 positive=1'','
    if (-not $fenceStep.Success -or -not @($fenceStep.Value.Split([char]10) | Where-Object { $_ -ceq $fenceMarker }).Count) {
        throw 'R244_FAIL_CLOSED_MARKER_NOT_BOUND_TO_NATIVE_GATE'
    }
    $r250Step = [regex]::Match($nativeJob.Value, '(?ms)^      - name: R250 native Win64 virtual unwind and SDK layout oracle\n.*?(?=^      - name:|\z)')
    if (-not $r250Step.Success -or
        $r250Step.Value -cnotmatch "(?m)^          Write-Output 'R250_NATIVE_UNWIND_CI_PASS'$") {
        throw 'R250_NATIVE_WITNESS_NOT_BOUND_TO_STEP'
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
        'on:'
        '  push:'
        '    branches: [main]'
        '  pull_request:'
        '    branches: [main]'
        '  workflow_dispatch:'
        '  windows-native:'
        '    needs: publication-policy'
        '    runs-on: windows-2022'
        '      - name: Exact native source identity'
        '      - name: Rust format'
        '        run: cargo fmt --all -- --check'
        '      - name: Strict Rust Clippy'
        '        run: cargo clippy --workspace --all-targets --locked -- -D warnings'
        '      - name: Native Rust regression tests'
        '        run: cargo test --workspace --locked -- --test-threads=1'
        '      - name: Cross-format Git blob SHA-1 and SHA-256'
        '      - name: Native executable build'
        '        run: cargo build --workspace --locked'
        '      - name: R285 source-bound native metadata CLI admission'
        '        shell: pwsh'
        '        run: |'
        '          $coverage = @(& $exe coverage $exe)'
        '          $triage = @(& $exe triage $exe)'
        '          Write-Output ''R285_NATIVE_CLI_SOURCE_BOUNDARY_PASS positives=2 negatives=1'''
        '      - name: R288 fail-closed owner admission mutation negative'
        '        shell: pwsh'
        '        run: |'
        '          pwsh -NoProfile -NonInteractive -File ./tests/r288-owner-title-admission.ps1'
        '          if ($LASTEXITCODE -ne 0) { throw ''R288_OWNER_ADMISSION_MUTATION_FAILED'' }'
        '          Write-Output ''R288_OWNER_ADMISSION_MUTATION_CI_PASS'''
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
        '          $r250ExpectedMarkers = @('
        '              ''R250_TWO_IMPORT_WIN64_ABI_PASS cases=6'','
        '              ''R250_TWO_IMPORT_MUTANTS_REJECTED cases=15'','
        '              ''R250_CLI_TWO_IMPORT_PASS positives=6 negatives=5'','
        '              ''R250_WIN32_HOST_IAT_NATIVE_PASS'','
        '              ''R250_HOST_IMPORT_MUTANTS_REJECTED cases=8'','
        '              ''R250_WIN32_HOST_IAT_CLI_PASS positives=1 negatives=2'','
        '              ''R250_NAMED_PID_HOST_ABI_PASS cases=6 negatives=8'','
        '              ''R250_CLI_PID_HOST_IAT_PASS positives=4 negatives=4'''
        '          )'
        '          foreach ($marker in $r250ExpectedMarkers) {'
        '            if (($bridgeResults -join "`n") -notlike (''*'' + $marker + ''*'')) {'
        '              throw (''R250_REQUIRED_MARKER_MISSING '' + $marker)'
        '            }'
        '          }'
        '          $r259ExpectedMarkers = @('
        '              ''R259_APISET_NATIVE_TWO_IMPORT_PASS'','
        '              ''R259_APISET_NEGATIVE_PASS mutants=7 oversized=1'','
        '              ''R259_APISET_LIFETIMES_PASS serial=256 parallel=256'''
        '          )'
        '          foreach ($marker in $r259ExpectedMarkers) {'
        '            if (($bridgeResults -join [Environment]::NewLine) -notlike (''*'' + $marker + ''*'')) {'
        '              throw (''R259_REQUIRED_MARKER_MISSING '' + $marker)'
        '            }'
        '          }'
        '          Write-Output ''R259_APISET_NATIVE_CI_PASS cases=3'''
        '      - name: R235 bounded host work budget differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $budgetResults = @(& cargo.exe test --locked --offline --test work_budget -- --nocapture --test-threads=1)'
        '      - name: R236 native DXGI budget ABI selftest'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $observedDxgi = @(& pwsh -NoProfile -NonInteractive -File ./tests/r236-dxgi-budget.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '      - name: R237 changing DXGI budget admission differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $dynamicResults = @(& cargo.exe test --locked --offline --test dxgi_admission -- --nocapture --test-threads=1)'
        '      - name: R240 native D3D12 copy fence selftest'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $d3d12Results = @(& pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '          $r244ExpectedMarkers = @('
        '              ''R244_FAIL_CLOSED_DIFFERENTIAL_PASS negatives=4 positive=1'','
        '              ''R240_NATIVE_D3D12_CI_SELFTEST_PASS'''
        '          )'
        '      - name: R271 DXIL source-keyed precompile cache differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $cacheResults = @(& pwsh -NoProfile -NonInteractive -File ./tests/r271-precompile-cache.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '          if ($LASTEXITCODE -ne 0 -or $cacheResults -cnotcontains ''R271_DXIL_PRECOMPILE_HIT_MISS_PASS cases=2'' -or $cacheResults -cnotcontains ''R271_DXIL_PRECOMPILE_NO_REWRITE_PASS'' -or $cacheResults -cnotcontains ''R271_DXIL_PRECOMPILE_INVALIDATION_PASS cases=3'' -or $cacheResults -cnotcontains ''R271_DXIL_PRECOMPILE_NEGATIVES_PASS cases=4'' -or $cacheResults -cnotcontains ''R272_SOURCE_PREPROCESSOR_NEGATIVES_PASS cases=2'' -or $cacheResults -cnotcontains ''R279_DXIL_FORGED_DIGEST_MAGIC_NEGATIVE_PASS cases=1'' -or $cacheResults -cnotcontains ''R280_DXBC_CONTAINER_SIZE_NEGATIVE_PASS cases=1'' -or $cacheResults -cnotcontains ''R284_DXBC_PART_BOUNDS_NEGATIVES_PASS cases=2'' -or $cacheResults -cnotcontains ''R285_DXBC_PART_SPAN_NEGATIVES_PASS cases=2'' -or $cacheResults -cnotcontains ''R271_OWNED_TEST_SCRATCH_CLEANED'') {'
        '            throw ''R271_PRECOMPILE_NATIVE_CI_FAILED'''
        '          }'
        '          $cacheResults | ForEach-Object { Write-Output $_ }'
        '          Write-Output ''R271_PRECOMPILE_NATIVE_CI_PASS'''
        '      - name: R259 native DXIL compute selftest'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $computeResults = @(& pwsh -NoProfile -NonInteractive -File ./tests/r259-dxil-compute.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '      - name: R250 native Win64 virtual unwind and SDK layout oracle'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $layout = @(& pwsh -NoProfile -NonInteractive -File ./tests/r250-win64-context-layout.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '          $native = @(& cargo.exe test --locked --offline --test import_bridge r250_cli_reconstructs_native_prolog_body_and_epilog -- --nocapture --test-threads=1)'
        '          Write-Output ''R250_NATIVE_UNWIND_CI_PASS'''
        '      - name: R253 first-hop redacted import coverage differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $firstHop = @(& cargo.exe test --locked --offline --test import_symbols r253_first_hop_coverage_is_redacted_and_never_admits_guest_execution -- --exact --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($firstHop -join "`n") -notlike ''*R253_FIRST_HOP_REDACTED_CANDIDATE_PASS positives=1 negatives=2*'')) {'
        '            throw ''R253_NATIVE_FIRST_HOP_ORACLE_FAILED'''
        '          }'
        '          Write-Output ''R253_FIRST_HOP_NATIVE_CI_PASS'''
        '      - name: R255 first-uncovered import-coordinate differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $uncovered = @(& cargo.exe test --locked --offline --test import_symbols r255_first_non_candidate_location_is_redacted_and_never_admits_guest_code -- --exact --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($uncovered -join "`n") -notlike ''*R255_FIRST_NON_CANDIDATE_DIFFERENTIAL_PASS cases=5*'')) {'
        '            throw ''R255_NATIVE_FIRST_DIFFERENCE_FAILED'''
        '          }'
        '          Write-Output ''R255_FIRST_UNCOVERED_NATIVE_CI_PASS'''
        '      - name: R255 source-bound import contract audit differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $audit = @(& cargo.exe test --locked --offline --test import_contracts -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0) { throw ''R255_IMPORT_CONTRACT_NATIVE_TEST_FAILED'' }'
        '          $r255ExpectedMarkers = @('
        '              ''R253_CONTRACT_FIRST_GAP_CLI_PASS'','
        '              ''R253_LATE_INVALID_ORDINAL_NO_PARTIAL_RECEIPT_PASS'','
        '              ''R253_DLL_CASE_AND_SYMBOL_CASE_DIFFERENTIAL_PASS'','
        '              ''R253_MALFORMED_IAT_NO_PARTIAL_RECEIPT_PASS'','
        '              ''R253_SHARED_PARSER_DIFFERENTIAL_PASS positives=2 negatives=2'','
        '              ''R256_APISET_BOOST_FIRST_IMPORT_PASS'','
        '              ''R256_APISET_CASE_VERSION_DIFFERENTIAL_PASS'','
        '              ''R256_ALL_KNOWN_APISET_STILL_NO_BOOT_PASS'','
        '              ''R256_APISET_ORDINAL_NO_INFERRED_NAME_PASS'','
        '              ''R256_APISET_LATE_INVALID_NO_PARTIAL_REPORT_PASS'','
        '              ''R257_APISET_PID_TID_SHARED_FIRST_HOP_PASS'','
        '              ''R257_APISET_PID_TID_NEGATIVES_PASS'''
        '          )'
        '          foreach ($marker in $r255ExpectedMarkers) {'
        '            if (($audit -join "`n") -notlike (''*'' + $marker + ''*'')) {'
        '              throw (''R255_IMPORT_CONTRACT_WITNESS_MISSING '' + $marker)'
        '            }'
        '          }'
        '          Write-Output ''R255_IMPORT_CONTRACT_CI_PASS cases=5'''
        '          Write-Output ''R256_APISET_TYPED_CONTRACT_CI_PASS cases=5'''
        '          Write-Output ''R257_APISET_PID_TID_CI_PASS cases=2'''
        '      - name: R257 read-only external runtime observer selftest'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $probe = @(& pwsh -NoProfile -NonInteractive -File ./tests/r257-victory-live.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '          if ($LASTEXITCODE -ne 0 -or (($probe -join "`n") -notlike ''*R257_NATIVE_OBSERVER_CONTRACT_PASS cases=5*'')) {'
        '            throw ''R257_OBSERVER_CI_SELFTEST_FAILED'''
        '          }'
        '      - name: R264 public API-set loader first-gap differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $apiSetProbe = @(& cargo.exe test --locked --offline --test import_contracts r264_ -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($apiSetProbe -join [Environment]::NewLine) -notlike ''*R264_SINGLE_SCAN_FIRST_GAP_PASS*'') -or (($apiSetProbe -join [Environment]::NewLine) -notlike ''*R264_APISET_LOADER_NAME_ONLY_PASS*'') -or (($apiSetProbe -join [Environment]::NewLine) -notlike ''*R264_V110_PUBLIC_APISET_LOADER_PASS*'') -or (($apiSetProbe -join [Environment]::NewLine) -notlike ''*R264_APISET_CASE_MODULE_ORDINAL_NEGATIVES_PASS cases=4*'') -or (($apiSetProbe -join [Environment]::NewLine) -notlike ''*R264_CORRUPT_IAT_NO_PARTIAL_OBSERVATION_PASS*'')) {'
        '            throw ''R264_APISET_NATIVE_CI_FAILED'''
        '          }'
        '          Write-Output ''R264_APISET_NATIVE_CI_PASS'''
        '      - name: R263 bounded first-gap host export name differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $hostProbe = @(& cargo.exe test --locked --offline --test import_contracts r26 -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($hostProbe -join [Environment]::NewLine) -notlike ''*R263_PUBLIC_HOST_NAME_ONLY_PASS*'') -or (($hostProbe -join [Environment]::NewLine) -notlike ''*R263_WRONG_CASE_MODULE_ORDINAL_REJECTED cases=3*'') -or (($hostProbe -join [Environment]::NewLine) -notlike ''*R263_LATE_CORRUPT_IAT_NO_RECEIPT_PASS*'') -or (($hostProbe -join [Environment]::NewLine) -notlike ''*R264_SINGLE_VALIDATED_IMPORT_PASS*'') -or (($hostProbe -join [Environment]::NewLine) -notlike ''*R264_LATE_INVALID_IAT_NO_ADVISORY_PASS*'')) {'
        '            throw ''R263_HOST_NAME_CI_FAILED'''
        '          }'
        '          Write-Output ''R263_FIRST_GAP_HOST_NAME_CI_PASS'''
        '      - name: R261 bounded live DXGI telemetry differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $live = @(& cargo.exe test --locked --offline --test r256_gpu_fence_trace r261_ -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($live -join "`n") -notlike ''*R261_LIVE_DXGI_FIELDS_REJECTED cases=4*'') -or (($live -join "`n") -notlike ''*R261_LIVE_OVERBUDGET_ALLOWED cases=1*'')) {'
        '            throw ''R261_GPU_LIVE_CI_FAILED'''
        '          }'
        '          Write-Output ''R261_GPU_LIVE_NATIVE_CI_PASS'''
        '      - name: R262 sparse PE image header-only native differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $sparse = @(& cargo.exe test --locked --offline --test sparse_layout -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($sparse -join [Environment]::NewLine) -notlike ''*R262_LARGE_LAYOUT_CLI_PASS*'') -or (($sparse -join [Environment]::NewLine) -notlike ''*R262_SPARSE_NEGATIVES_PASS cases=7*'') -or (($sparse -join [Environment]::NewLine) -notlike ''*R262_HEADER_ONLY_PLAN_PASS file_virtual=1073741824 header_read_limit=2048*'') -or (($sparse -join [Environment]::NewLine) -notlike ''*R262_REORDERED_NONOVERLAP_PASS*'')) {'
        '            throw ''R262_SPARSE_NATIVE_CI_FAILED'''
        '          }'
        '          Write-Output ''R262_SPARSE_NATIVE_CI_PASS cases=4'''
        '      - name: R264 Windows sparse virtual memory ownership differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $vm = @(& cargo.exe test --locked --offline --test sparse_vm -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($vm -join [Environment]::NewLine) -notlike ''*R264_VIRTUAL_RESERVE_SELECTIVE_COMMIT_PASS reserved=201326592 committed=8192*'') -or (($vm -join [Environment]::NewLine) -notlike ''*R264_PRECOMMIT_FAIL_CLOSED_PASS negatives=7*'') -or (($vm -join [Environment]::NewLine) -notlike ''*R264_MALFORMED_RESERVATION_REJECTED cases=5*'') -or (($vm -join [Environment]::NewLine) -notlike ''*R264_RELEASE_CYCLES_PASS cycles=32 guest_executed=0*'')) {'
        '            throw ''R264_SPARSE_VM_NATIVE_CI_FAILED'''
        '          }'
        '          Write-Output ''R264_SPARSE_VM_NATIVE_CI_PASS cases=4'''
        '      - name: R266 sparse PE raw-byte Win32 read-only differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $rawPages = @(& cargo.exe test --locked --offline --test sparse_raw_pages -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($rawPages -join [Environment]::NewLine) -notlike ''*R266_RAW_PAGE_ORACLE_PASS reserved=201326592 committed=12288 pages=3 guest_executed=0*'') -or (($rawPages -join [Environment]::NewLine) -notlike ''*R266_FILE_METADATA_NEGATIVES_PASS cases=5*'') -or (($rawPages -join [Environment]::NewLine) -notlike ''*R266_PAGE_PRECOMMIT_NEGATIVES_PASS cases=7*'') -or (($rawPages -join [Environment]::NewLine) -notlike ''*R266_PAGE_COPY_RELEASE_PASS cycles=64 guest_executed=0*'')) {'
        '            throw ''R266_NATIVE_RAW_PAGE_CI_FAILED'''
        '          }'
        '          Write-Output ''R266_NATIVE_RAW_PAGE_CI_PASS cases=4'''
        '      - name: R268 exact PE Win64 six-argument indirect IAT differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $sixArgs = @(& cargo.exe test --locked --offline --test six_arg_import -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or ($sixArgs -cnotcontains ''test r268_six_win64_arguments_survive_indirect_iat_call ... R268_SIX_ARG_IAT_NATIVE_PASS cases=10'') -or ($sixArgs -cnotcontains ''test r268_nonallowlisted_machine_and_import_mutations_are_rejected ... R268_SIX_ARG_MUTANTS_REJECTED cases=12'') -or ($sixArgs -cnotcontains ''test r268_repeat_native_wx_iat_and_unwind_lifetimes ... R268_SIX_ARG_LIFETIME_PASS iterations=32'')) {'
        '            throw ''R268_SIX_ARG_NATIVE_CI_FAILED'''
        '          }'
        '          $sixArgs | ForEach-Object { Write-Output $_ }'
        '          Write-Output ''R268_SIX_ARG_CI_PASS cases=3'''
        '      - name: R269 fixed PE owned Win64 thread IAT differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $ownedThread = @(& cargo.exe test --locked --offline --test owned_thread_import -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($ownedThread -join [Environment]::NewLine) -notlike ''*R269_GUEST_IAT_OWNED_THREAD_PASS cases=4*'') -or (($ownedThread -join [Environment]::NewLine) -notlike ''*R269_GUEST_IAT_NEGATIVES_PASS cases=15*'') -or (($ownedThread -join [Environment]::NewLine) -notlike ''*R269_GUEST_IAT_THREAD_LIFETIME_PASS iterations=32*'')) {'
        '            throw ''R269_OWNED_THREAD_IAT_CI_FAILED'''
        '          }'
        '          $ownedThread | ForEach-Object { Write-Output $_ }'
        '          Write-Output ''R269_OWNED_THREAD_IAT_NATIVE_CI_PASS cases=3'''
        '      - name: R269 native GPU failure witness differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $fault = @(& cargo.exe test --locked --offline --test r256_gpu_fence_trace r269_native_gpu_failure_cannot_hide_behind_complete_success_receipt -- --exact --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($fault -join [Environment]::NewLine) -notlike ''*R269_GPU_FAULT_WITNESS_NEGATIVES_PASS cases=10*'')) {'
        '            throw ''R269_NATIVE_GPU_FAULT_CI_FAILED'''
        '          }'
        '          $fault | ForEach-Object { Write-Output $_ }'
        '          Write-Output ''R269_NATIVE_GPU_FAULT_CI_PASS'''
        '      - name: R258 bounded WER fail-fast signature differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $wer = @(& pwsh -NoProfile -NonInteractive -File ./tests/r258-wer-crash.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '          if ($LASTEXITCODE -ne 0 -or (($wer -join "`n") -notlike ''*R258_NATIVE_WER_CONTRACT_PASS cases=9*'')) {'
        '            throw ''R258_WER_CI_DIFFERENTIAL_FAILED'''
        '          }'
        '      - name: R260 bounded x64 minidump and CLI differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $dump = @(& cargo.exe test --locked --offline --test minidump_fault -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or'
        '              (($dump -join "`n") -notlike ''*R260_MINIDUMP_SYNTHETIC_PASS cases=9 negatives=8*'') -or'
        '              (($dump -join "`n") -notlike ''*R260_MINIDUMP_CLI_ROUNDTRIP_PASS*'') -or'
        '              (($dump -join "`n") -notlike ''*R260_MINIDUMP_CLI_BAD_MAGIC_REJECTED_PASS*'')) {'
        '            throw ''R260_MINIDUMP_CI_DIFFERENTIAL_FAILED'''
        '          }'
    ) -join [Environment]::NewLine
    Assert-NativeCi $nativeFixture
    # R271: an omitted manual trigger must fail before native gate acceptance.
    $withoutDispatch = $nativeFixture.Replace('  workflow_dispatch:', '')
    $caught = $false
    try { Assert-NativeCi $withoutDispatch } catch {
        $caught = $_.Exception.Message -ceq 'R271_EXACT_MAIN_DISPATCH_REQUIRED'
    }
    if (-not $caught) { throw 'R271_MANUAL_DISPATCH_FAIL_OPEN' }
    Write-Output 'R271_MANUAL_DISPATCH_NEGATIVE_PASS cases=1'
    # R275: manual workflow success is not a PR merge-context status.
    # Both default-branch push and pull_request triggers are mandatory.
    $separator = [Environment]::NewLine
    $requiredEvents = @(
        ('  push:' + $separator + '    branches: [main]')
        ('  pull_request:' + $separator + '    branches: [main]')
    )
    foreach ($event in $requiredEvents) {
        if (-not $nativeFixture.Contains($event)) { throw 'R275_CI_EVENT_FIXTURE_DRIFT' }
        foreach ($mutation in @('', $event.Replace('[main]', '[dev]'))) {
            $mutant = $nativeFixture.Replace($event, $mutation)
            if ($mutant -ceq $nativeFixture) { throw 'R275_EVENT_MUTANT_NOT_APPLIED' }
            $caught = $false
            try { Assert-NativeCi $mutant } catch {
                $caught = $_.Exception.Message -ceq 'R275_DEFAULT_BRANCH_EVENT_REQUIRED'
            }
            if (-not $caught) { throw 'R275_EVENT_TRIGGER_FAIL_OPEN' }
        }
    }
    Write-Output 'R275_DEFAULT_BRANCH_EVENT_NEGATIVES_PASS cases=4'
    # R277: duplicated or missing root event map must never get a PASS.
    foreach ($mutant in @(
        $nativeFixture.Replace('on:', ''),
        ($nativeFixture + [Environment]::NewLine + 'on:' + [Environment]::NewLine + '  workflow_dispatch:')
    )) {
        if ($mutant -ceq $nativeFixture) { throw 'R277_ROOT_EVENT_MUTANT_NOT_APPLIED' }
        $caught = $false
        try { Assert-NativeCi $mutant } catch {
            $caught = $_.Exception.Message -ceq 'R277_ON_BLOCK_REQUIRED'
        }
        if (-not $caught) { throw 'R277_EVENT_ROOT_FAIL_OPEN' }
    }
    Write-Output 'R277_EVENT_ROOT_NEGATIVES_PASS cases=2'
    # R252 test-first: losing a mandatory R250 marker or its assertion must fail.
    $r252Mutations = @(
        '              ''R250_TWO_IMPORT_WIN64_ABI_PASS cases=6'','
        '              ''R250_CLI_PID_HOST_IAT_PASS positives=4 negatives=4'''
        '              throw (''R250_REQUIRED_MARKER_MISSING '' + $marker)'
    )
    foreach ($removed in $r252Mutations) {
        $mutant = $nativeFixture.Replace($removed, '')
        if ($removed -like '*R250_CLI_PID_HOST_IAT_PASS*') {
            # Removing the final array element must also remove the previous comma.
            $mutant = $mutant.Replace(
                "              'R250_NAMED_PID_HOST_ABI_PASS cases=6 negatives=8',",
                "              'R250_NAMED_PID_HOST_ABI_PASS cases=6 negatives=8'")
        }
        if ($mutant -ceq $nativeFixture) { throw 'R252_MUTANT_NOT_APPLIED' }
        $caught = $false
        try { Assert-NativeCi $mutant } catch {
            $caught = $_.Exception.Message -like 'R252_*'
        }
        if (-not $caught) { throw ('R252_R250_MARKER_FAIL_OPEN ' + $removed) }
    }
    $r252NoThrow = $nativeFixture.Replace(
        '              throw (''R250_REQUIRED_MARKER_MISSING '' + $marker)',
        '              Write-Output (''R250_REQUIRED_MARKER_MISSING '' + $marker)')
    $caught = $false
    try { Assert-NativeCi $r252NoThrow } catch {
        $caught = $_.Exception.Message -like 'R252_*'
    }
    if (-not $caught) { throw 'R252_NO_THROW_MARKER_CHECK_ACCEPTED' }
    Write-Output 'R252_R250_MARKER_NEGATIVES_PASS cases=4'
    foreach ($drop in @('    needs: publication-policy', '      - name: Native Rust regression tests', '      - name: Cross-format Git blob SHA-1 and SHA-256', '      - name: R228 bounded native import scan', '      - name: Native executable positive and negative', '      - name: R222 native Windows import TLS differential', '          $observed = @(& $script -RepoRoot $env:GITHUB_WORKSPACE)', '      - name: R230 native x64 machine code differential', '          $entryResults = @(& cargo.exe test --locked --offline --test native_entry -- --nocapture --test-threads=1)', '      - name: R233 fixed synthetic PE entry differential', '          $mappedResults = @(& cargo.exe test --locked --offline --test mapped_entry -- --nocapture --test-threads=1)', '      - name: R234 fixed Win64 synthetic IAT callback differential', '          $bridgeResults = @(& cargo.exe test --locked --offline --test import_bridge -- --nocapture --test-threads=1)', '      - name: R235 bounded host work budget differential', '          $budgetResults = @(& cargo.exe test --locked --offline --test work_budget -- --nocapture --test-threads=1)')) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $_.Exception.Message -like 'R211_NATIVE_CI_INCOMPLETE *' }
        if (-not $caught) { throw ('R216_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    # R287: a source-matched native CLI is not optional. Deleting each
    # required line from the actual workflow must fail closed.
    $r287Required = @(
        '      - name: R285 source-bound native metadata CLI admission'
        '          $coverage = @(& $exe coverage $exe)'
        '          $triage = @(& $exe triage $exe)'
        "          Write-Output 'R285_NATIVE_CLI_SOURCE_BOUNDARY_PASS positives=2 negatives=1'"
    )
    foreach ($requiredLine in $r287Required) {
        if (-not $nativeFixture.Contains($requiredLine)) { throw 'R287_CLI_FIXTURE_MISSING' }
        $mutant = $nativeFixture.Replace($requiredLine, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R287_NATIVE_CLI_GATE_FAIL_OPEN ' + $requiredLine) }
    }
    Write-Output 'R287_NATIVE_CLI_GATE_NEGATIVES_PASS cases=4'
    # R288: deleting the Windows mutation-test invocation or its fail gate
    # must not produce a green publication policy.
    $r288Required = @(
        '      - name: R288 fail-closed owner admission mutation negative'
        '          pwsh -NoProfile -NonInteractive -File ./tests/r288-owner-title-admission.ps1'
        '          if ($LASTEXITCODE -ne 0) { throw ''R288_OWNER_ADMISSION_MUTATION_FAILED'' }'
        "          Write-Output 'R288_OWNER_ADMISSION_MUTATION_CI_PASS'"
    )
    foreach ($requiredLine in $r288Required) {
        if (-not $nativeFixture.Contains($requiredLine)) { throw 'R288_CI_FIXTURE_MISSING' }
        $mutant = $nativeFixture.Replace($requiredLine, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $_.Exception.Message -like 'R211_NATIVE_CI_INCOMPLETE *' }
        if (-not $caught) { throw ('R288_CI_FAIL_OPEN ' + $requiredLine) }
    }
    Write-Output 'R288_OWNER_ADMISSION_CI_MUTANTS_PASS cases=4'
    # R235 - mutate the original full synthetic native job; expect rejection.
    $cargoCommands = @(
        '        run: cargo fmt --all -- --check'
        '        run: cargo clippy --workspace --all-targets --locked -- -D warnings'
        '        run: cargo test --workspace --locked -- --test-threads=1'
        '        run: cargo build --workspace --locked'
    )
    foreach ($command in $cargoCommands) {
        if (-not $nativeFixture.Contains($command)) { throw ('R235_NOOP_FIXTURE_MISSING ' + $command) }
        $mutant = $nativeFixture.Replace($command, "        run: Write-Output 'R235_NOOP'")
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R235_CARGO_NOOP_ACCEPTED ' + $command) }
    }
    Write-Output 'R235_CARGO_NOOP_MUTANTS_REJECTED cases=4'
    # R289: default-members must not silently exclude new workspace crates.
    foreach ($scoped in @(
        '        run: cargo clippy --workspace --all-targets --locked -- -D warnings'
        '        run: cargo test --workspace --locked -- --test-threads=1'
        '        run: cargo build --workspace --locked'
    )) {
        if (-not $nativeFixture.Contains($scoped)) { throw ('R289_SCOPE_FIXTURE_MISSING ' + $scoped) }
        $mutant = $nativeFixture.Replace($scoped, $scoped.Replace(' --workspace', ''))
        if ($mutant -ceq $nativeFixture) { throw 'R289_SCOPE_MUTATION_NOT_APPLIED' }
        $caught = $false
        try { Assert-NativeCi $mutant } catch {
            $caught = $_.Exception.Message -like 'R235_NATIVE_CARGO_COMMAND_MISMATCH*'
        }
        if (-not $caught) { throw 'R289_UNSCOPED_CARGO_ADMITTED' }
    }
    Write-Output 'R289_WORKSPACE_SCOPE_NEGATIVES_PASS cases=3'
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
    # R236 refuses a missing native DXGI step, missing exact invocation
    # and a command displaced into an unrelated CI step.
    $r236Command = '          $observedDxgi = @(& pwsh -NoProfile -NonInteractive -File ./tests/r236-dxgi-budget.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
    foreach ($drop in @('      - name: R236 native DXGI budget ABI selftest', $r236Command)) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R236_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    $misplaced = $nativeFixture.Replace($r236Command, '')
    $misplaced = $misplaced.Replace('      - name: Rust format', ($r236Command + "`n      - name: Rust format"))
    $caught = $false
    try { Assert-NativeCi $misplaced } catch { $caught = $true }
    if (-not $caught) { throw 'R236_MISPLACED_COMMAND_ACCEPTED' }
    Write-Output 'R236_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=3'
    # Fail closed on the R237 step or its command disappearing, being moved,
    # or being replaced by an advisory disabled command.
    $r237Command = '          $dynamicResults = @(& cargo.exe test --locked --offline --test dxgi_admission -- --nocapture --test-threads=1)'
    foreach ($drop in @('      - name: R237 changing DXGI budget admission differential', $r237Command)) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R237_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    $moved = $nativeFixture.Replace($r237Command, '')
    $moved = $moved.Replace('      - name: Rust format', ($r237Command + "`n      - name: Rust format"))
    $caught = $false
    try { Assert-NativeCi $moved } catch { $caught = $true }
    if (-not $caught) { throw 'R237_MISPLACED_NATIVE_GATE_ACCEPTED' }
    $disabled = $nativeFixture.Replace('      - name: R237 changing DXGI budget admission differential', "      - name: R237 changing DXGI budget admission differential`n        if: false")
    $caught = $false
    try { Assert-NativeCi $disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R237_SKIPPED_NATIVE_GATE_ACCEPTED' }
    Write-Output 'R237_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=4'
    # R240: original compiler + mutation controls must stay in a named,
    # enabled Windows native CI step with the exact executable invocation.
    $r240Step = '      - name: R240 native D3D12 copy fence selftest'
    $r240Cmd = '          $d3d12Results = @(& pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
    foreach ($drop in @($r240Step, $r240Cmd)) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R240_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    $moved = $nativeFixture.Replace($r240Cmd, '')
    $moved = $moved.Replace('      - name: Rust format', ($r240Cmd + [Environment]::NewLine + '      - name: Rust format'))
    $caught = $false
    try { Assert-NativeCi $moved } catch { $caught = $true }
    if (-not $caught) { throw 'R240_MISPLACED_NATIVE_GATE_ACCEPTED' }
    $skipped = $nativeFixture.Replace($r240Step, ($r240Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R240_SKIPPED_NATIVE_GATE_ACCEPTED' }
    Write-Output 'R240_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=4'
    $r259Step = '      - name: R259 native DXIL compute selftest'
    $r259Cmd = '          $computeResults = @(& pwsh -NoProfile -NonInteractive -File ./tests/r259-dxil-compute.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
    foreach ($drop in @($r259Step, $r259Cmd)) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R259_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    $disabled = $nativeFixture.Replace($r259Step, ($r259Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R259_SKIPPED_NATIVE_GATE_ACCEPTED' }
    Write-Output 'R259_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=3'
    # R271: each missing native witness, command, throw or disabled
    # workflow step must reject publication, not merely suppress a PASS.
    $r271Step = '      - name: R271 DXIL source-keyed precompile cache differential'
    $r271Missing = @(
        $r271Step
        '          $cacheResults = @(& pwsh -NoProfile -NonInteractive -File ./tests/r271-precompile-cache.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        'R271_DXIL_PRECOMPILE_HIT_MISS_PASS cases=2'
        'R271_DXIL_PRECOMPILE_NO_REWRITE_PASS'
        'R271_DXIL_PRECOMPILE_INVALIDATION_PASS cases=3'
        'R271_DXIL_PRECOMPILE_NEGATIVES_PASS cases=4'
        'R272_SOURCE_PREPROCESSOR_NEGATIVES_PASS cases=2'
        'R279_DXIL_FORGED_DIGEST_MAGIC_NEGATIVE_PASS cases=1'
        'R280_DXBC_CONTAINER_SIZE_NEGATIVE_PASS cases=1'
        'R284_DXBC_PART_BOUNDS_NEGATIVES_PASS cases=2'
        'R285_DXBC_PART_SPAN_NEGATIVES_PASS cases=2'
        'R271_OWNED_TEST_SCRATCH_CLEANED'
        '            throw ''R271_PRECOMPILE_NATIVE_CI_FAILED'''
        '          Write-Output ''R271_PRECOMPILE_NATIVE_CI_PASS'''
    )
    foreach ($missing in $r271Missing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R271_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R271_NATIVE_CI_FAIL_OPEN ' + $missing) }
    }
    $disabled271 = $nativeFixture.Replace($r271Step, ($r271Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabled271 } catch { $caught = $true }
    if (-not $caught) { throw 'R271_NATIVE_CI_DISABLED_ACCEPTED' }
    Write-Output 'R271_NATIVE_CI_NEGATIVES_PASS cases=14'
    # R250 RED: removing, relocating or disabling the SDK/Rust oracle
    # must make publication policy reject the workflow.
    $r250Step = '      - name: R250 native Win64 virtual unwind and SDK layout oracle'
    $r250Layout = '          $layout = @(& pwsh -NoProfile -NonInteractive -File ./tests/r250-win64-context-layout.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
    $r250Rust = '          $native = @(& cargo.exe test --locked --offline --test import_bridge r250_cli_reconstructs_native_prolog_body_and_epilog -- --nocapture --test-threads=1)'
    foreach ($drop in @($r250Step, $r250Layout, $r250Rust)) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R250_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    $moved = $nativeFixture.Replace($r250Layout, '')
    $moved = $moved.Replace('      - name: Rust format', ($r250Layout + [Environment]::NewLine + '      - name: Rust format'))
    $caught = $false
    try { Assert-NativeCi $moved } catch { $caught = $true }
    if (-not $caught) { throw 'R250_MISPLACED_NATIVE_GATE_ACCEPTED' }
    $skipped = $nativeFixture.Replace($r250Step, ($r250Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R250_SKIPPED_NATIVE_GATE_ACCEPTED' }
    $r250Marker = "          Write-Output 'R250_NATIVE_UNWIND_CI_PASS'"
    $withoutMarker = $nativeFixture.Replace($r250Marker, '')
    if ($withoutMarker -ceq $nativeFixture) { throw 'R250_MARKER_FIXTURE_MISSING' }
    $caught = $false
    try { Assert-NativeCi $withoutMarker } catch { $caught = $true }
    if (-not $caught) { throw 'R250_NATIVE_WITNESS_REMOVAL_ACCEPTED' }
    Write-Output 'R250_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=6'
    $r253Step = '      - name: R253 first-hop redacted import coverage differential'
    $r253Cmd = '          $firstHop = @(& cargo.exe test --locked --offline --test import_symbols r253_first_hop_coverage_is_redacted_and_never_admits_guest_execution -- --exact --nocapture --test-threads=1)'
    $r253Throw = '            throw ''R253_NATIVE_FIRST_HOP_ORACLE_FAILED'''
    foreach ($drop in @($r253Step, $r253Cmd, $r253Throw)) {
        if (-not $nativeFixture.Contains($drop)) { throw 'R253_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R253_MANDATORY_CI_CONTRACT_BYPASSED ' + $drop) }
    }
    $skipped = $nativeFixture.Replace($r253Step, ($r253Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R253_SKIPPED_CI_STEP_ACCEPTED' }
    Write-Output 'R253_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=4'
    # R255 first-uncovered coordinate evidence must be a distinct enabled CI gate.
    $r255CoordinateStep = '      - name: R255 first-uncovered import-coordinate differential'
    $r255CoordinateCmd = '          $uncovered = @(& cargo.exe test --locked --offline --test import_symbols r255_first_non_candidate_location_is_redacted_and_never_admits_guest_code -- --exact --nocapture --test-threads=1)'
    $r255CoordinateThrow = '            throw ''R255_NATIVE_FIRST_DIFFERENCE_FAILED'''
    foreach ($drop in @($r255CoordinateStep, $r255CoordinateCmd, $r255CoordinateThrow)) {
        if (-not $nativeFixture.Contains($drop)) { throw 'R255_COORDINATE_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R255_COORDINATE_CI_BYPASS ' + $drop) }
    }
    $skip = $nativeFixture.Replace($r255CoordinateStep, ($r255CoordinateStep + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $skip } catch { $caught = $true }
    if (-not $caught) { throw 'R255_COORDINATE_DISABLED_CI_ACCEPTED' }
    $noMarker = $nativeFixture.Replace("          Write-Output 'R255_FIRST_UNCOVERED_NATIVE_CI_PASS'", '')
    $caught = $false
    try { Assert-NativeCi $noMarker } catch { $caught = $true }
    if (-not $caught) { throw 'R255_COORDINATE_MISSING_MARKER_ACCEPTED' }
    Write-Output 'R255_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=5'
    # R255 test-first fail-open: the real contract test command and five
    # negative/positive witnesses must be required in native Windows CI.
    $r255Step = '      - name: R255 source-bound import contract audit differential'
    $r255Cmd = '          $audit = @(& cargo.exe test --locked --offline --test import_contracts -- --nocapture --test-threads=1)'
    $r255Marker = '              ''R253_CONTRACT_FIRST_GAP_CLI_PASS'','
    $r255Throw = '              throw (''R255_IMPORT_CONTRACT_WITNESS_MISSING '' + $marker)'
    foreach ($removed in @($r255Step, $r255Cmd, $r255Marker, $r255Throw)) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R255_MUTANT_NOT_APPLIED' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R255_CONTRACT_CI_FAIL_OPEN ' + $removed) }
    }
    $r255Skipped = $nativeFixture.Replace(
        $r255Step, ($r255Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $r255Skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R255_DISABLED_CONTRACT_STEP_ACCEPTED' }
    Write-Output 'R255_CONTRACT_CI_NEGATIVES_PASS cases=5'
    # R256 GREEN: removal of any one typed API-set witness, or its
    # native success marker, must be rejected by the real AST gate.
    $r256Witnesses = @(
        "              'R256_APISET_BOOST_FIRST_IMPORT_PASS',"
        "              'R256_APISET_CASE_VERSION_DIFFERENTIAL_PASS',"
        "              'R256_ALL_KNOWN_APISET_STILL_NO_BOOT_PASS',"
        "              'R256_APISET_ORDINAL_NO_INFERRED_NAME_PASS',"
        "              'R256_APISET_LATE_INVALID_NO_PARTIAL_REPORT_PASS'"
        "          Write-Output 'R256_APISET_TYPED_CONTRACT_CI_PASS cases=5'"
    )
    foreach ($removed in $r256Witnesses) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R256_MUTANT_NOT_APPLIED' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R256_APISET_CI_FAIL_OPEN ' + $removed) }
    }
    Write-Output 'R256_APISET_CI_NEGATIVES_PASS cases=6'
    # R257: source-bound real Win64 contract markers must survive in their native step.
    $r257Witnesses = @(
        "              'R257_APISET_PID_TID_SHARED_FIRST_HOP_PASS',"
        "              'R257_APISET_PID_TID_NEGATIVES_PASS'"
        "          Write-Output 'R257_APISET_PID_TID_CI_PASS cases=2'"
    )
    foreach ($removed in $r257Witnesses) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R257_CI_FIXTURE_NOT_APPLIED' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R257_APISET_CI_FAIL_OPEN ' + $removed) }
    }
    Write-Output 'R257_APISET_CI_NEGATIVES_PASS cases=3'
    # R257 RED controls: command loss, marker loss, throw loss and disabled step.
    $r257Step = '      - name: R257 read-only external runtime observer selftest'
    $r257Cmd = '          $probe = @(& pwsh -NoProfile -NonInteractive -File ./tests/r257-victory-live.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
    $r257Marker = 'R257_NATIVE_OBSERVER_CONTRACT_PASS cases=5'
    $r257Throw = '            throw ''R257_OBSERVER_CI_SELFTEST_FAILED'''
    foreach ($drop in @($r257Step, $r257Cmd, $r257Marker, $r257Throw)) {
        if (-not $nativeFixture.Contains($drop)) { throw 'R257_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R257_NATIVE_CI_FAIL_OPEN ' + $drop) }
    }
    $skipped = $nativeFixture.Replace($r257Step,
        ($r257Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R257_DISABLED_NATIVE_OBSERVER_STEP_ACCEPTED' }
    Write-Output 'R257_NATIVE_CI_NEGATIVES_PASS cases=5'
    # R258 GREEN: removing or disabling the native WER witness must
    # fail the same parser/AST gate used on the checked-in workflow.
    $r258Step = '      - name: R258 bounded WER fail-fast signature differential'
    $r258Command = '          $wer = @(& pwsh -NoProfile -NonInteractive -File ./tests/r258-wer-crash.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
    $r258Marker = 'R258_NATIVE_WER_CONTRACT_PASS cases=9'
    $r258Throw = '            throw ''R258_WER_CI_DIFFERENTIAL_FAILED'''
    foreach ($removed in @($r258Step, $r258Command, $r258Marker, $r258Throw)) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R258_NATIVE_WER_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R258_WER_NATIVE_CI_FAIL_OPEN ' + $removed) }
    }
    $r258Skipped = $nativeFixture.Replace($r258Step,
        ($r258Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $r258Skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R258_WER_DISABLED_CI_ACCEPTED' }
    Write-Output 'R258_WER_NATIVE_CI_NEGATIVES_PASS cases=5'
    # R259: removing either native Win64 call witness, the required throw
    # or the step-local successful assertion must be caught by the AST gate.
    $r259Mutants = @(
        "              'R259_APISET_NATIVE_TWO_IMPORT_PASS',"
        "              'R259_APISET_NEGATIVE_PASS mutants=7 oversized=1',"
        "              'R259_APISET_LIFETIMES_PASS serial=256 parallel=256'"
        '              throw (''R259_REQUIRED_MARKER_MISSING '' + $marker)'
        "          Write-Output 'R259_APISET_NATIVE_CI_PASS cases=3'"
    )
    foreach ($removed in $r259Mutants) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R259_MUTANT_NOT_APPLIED' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R259_NATIVE_CI_FAIL_OPEN ' + $removed) }
    }
    Write-Output 'R259_NATIVE_CI_NEGATIVES_PASS cases=5'

    # R261: mutation controls must reject name, command, throw, witnesses and skip.
    $r261Step = '      - name: R261 bounded live DXGI telemetry differential'
    $r261Command = '          $live = @(& cargo.exe test --locked --offline --test r256_gpu_fence_trace r261_ -- --nocapture --test-threads=1)'
    $r261Throw = '            throw ''R261_GPU_LIVE_CI_FAILED'''
    $r261Guard = 'R261_LIVE_DXGI_FIELDS_REJECTED cases=4'
    $r261OverBudget = 'R261_LIVE_OVERBUDGET_ALLOWED cases=1'
    foreach ($removed in @($r261Step, $r261Command, $r261Throw, $r261Guard, $r261OverBudget)) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R261_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R261_NATIVE_CI_FAIL_OPEN ' + $removed) }
    }
    $disabled = $nativeFixture.Replace($r261Step,
        ($r261Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R261_NATIVE_DISABLED_STEP_ACCEPTED' }
    Write-Output 'R261_NATIVE_CI_NEGATIVES_PASS cases=6'
    # R264: required command, markers, throw and enabled status must fail closed.
    $r264Step = '      - name: R264 public API-set loader first-gap differential'
    $r264Cmd = '          $apiSetProbe = @(& cargo.exe test --locked --offline --test import_contracts r264_ -- --nocapture --test-threads=1)'
    $r264Throw = '            throw ''R264_APISET_NATIVE_CI_FAILED'''
    $r264Single = 'R264_SINGLE_SCAN_FIRST_GAP_PASS'
    $r264Version2 = 'R264_APISET_LOADER_NAME_ONLY_PASS'
    $r264Version0 = 'R264_V110_PUBLIC_APISET_LOADER_PASS'
    $r264Negative = 'R264_APISET_CASE_MODULE_ORDINAL_NEGATIVES_PASS cases=4'
    $r264Malformed = 'R264_CORRUPT_IAT_NO_PARTIAL_OBSERVATION_PASS'
    $r264Success = "          Write-Output 'R264_APISET_NATIVE_CI_PASS'"
    foreach ($removed in @($r264Step, $r264Cmd, $r264Throw, $r264Single,
        $r264Version2, $r264Version0, $r264Negative, $r264Malformed, $r264Success)) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R264_NATIVE_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R264_NATIVE_CI_FAIL_OPEN ' + $removed) }
    }
    $r264Disabled = $nativeFixture.Replace($r264Step,
        ($r264Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $r264Disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R264_NATIVE_CI_DISABLED_STEP_ACCEPTED' }
    Write-Output 'R264_NATIVE_CI_NEGATIVES_PASS cases=10'
    # R263: fail-closed mutants of the real named Windows source gate.
    $r263Step = '      - name: R263 bounded first-gap host export name differential'
    $r263Cmd = '          $hostProbe = @(& cargo.exe test --locked --offline --test import_contracts r26 -- --nocapture --test-threads=1)'
    $r263Throw = '            throw ''R263_HOST_NAME_CI_FAILED'''
    $r263Positive = 'R263_PUBLIC_HOST_NAME_ONLY_PASS'
    $r263Negatives = 'R263_WRONG_CASE_MODULE_ORDINAL_REJECTED cases=3'
    $r263Malformed = 'R263_LATE_CORRUPT_IAT_NO_RECEIPT_PASS'
    $r263Success = "          Write-Output 'R263_FIRST_GAP_HOST_NAME_CI_PASS'"
    foreach ($removed in @($r263Step, $r263Cmd, $r263Throw, $r263Positive,
        $r263Negatives, $r263Malformed, $r263Success)) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R263_NATIVE_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R263_NATIVE_CI_FAIL_OPEN ' + $removed) }
    }
    $r263Disabled = $nativeFixture.Replace($r263Step,
        ($r263Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $r263Disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R263_NATIVE_CI_DISABLED_ACCEPTED' }
    Write-Output 'R263_NATIVE_CI_NEGATIVES_PASS cases=8'
    # R264: the same required R263/R264 step must verify the one-pass
    # count and late-invalid IAT negative; omission is not a green test.
    foreach ($witness in @('R264_SINGLE_VALIDATED_IMPORT_PASS',
        'R264_LATE_INVALID_IAT_NO_ADVISORY_PASS')) {
        if (-not $nativeFixture.Contains($witness)) { throw 'R264_NATIVE_FIXTURE_DRIFT' }
        $missing = $nativeFixture.Replace($witness, '')
        $caught = $false
        try { Assert-NativeCi $missing } catch { $caught = $true }
        if (-not $caught) { throw ('R264_NATIVE_CI_FAIL_OPEN ' + $witness) }
    }
    Write-Output 'R264_NATIVE_CI_NEGATIVES_PASS cases=2'
    # R260: fail closed if the native test, exception witness, CLI witness,
    # rejection witness or throw disappears, or the whole step is disabled.
    $r260Step = '      - name: R260 bounded x64 minidump and CLI differential'
    $r260Cmd = '          $dump = @(& cargo.exe test --locked --offline --test minidump_fault -- --nocapture --test-threads=1)'
    $r260Mark = 'R260_MINIDUMP_SYNTHETIC_PASS cases=9 negatives=8'
    $r260Cli = 'R260_MINIDUMP_CLI_ROUNDTRIP_PASS'
    $r260Reject = 'R260_MINIDUMP_CLI_BAD_MAGIC_REJECTED_PASS'
    $r260Throw = '            throw ''R260_MINIDUMP_CI_DIFFERENTIAL_FAILED'''
    foreach ($removed in @($r260Step, $r260Cmd, $r260Mark, $r260Cli, $r260Reject, $r260Throw)) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R260_MINIDUMP_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R260_MINIDUMP_CI_FAIL_OPEN ' + $removed) }
    }
    $r260Skipped = $nativeFixture.Replace($r260Step,
        ($r260Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $r260Skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R260_MINIDUMP_DISABLED_CI_ACCEPTED' }
    Write-Output 'R260_MINIDUMP_NATIVE_CI_NEGATIVES_PASS cases=7'
    # R262 native test step cannot be omitted, disabled, or reduced to an
    # advisory "PASS" without executing both the positive and negative paths.
    $r262Step = '      - name: R262 sparse PE image header-only native differential'
    $r262Missing = @(
        $r262Step
        '          $sparse = @(& cargo.exe test --locked --offline --test sparse_layout -- --nocapture --test-threads=1)'
        '            throw ''R262_SPARSE_NATIVE_CI_FAILED'''
        'R262_LARGE_LAYOUT_CLI_PASS'
        'R262_SPARSE_NEGATIVES_PASS cases=7'
        'R262_HEADER_ONLY_PLAN_PASS file_virtual=1073741824 header_read_limit=2048'
        'R262_REORDERED_NONOVERLAP_PASS'
        '          Write-Output ''R262_SPARSE_NATIVE_CI_PASS cases=4'''
    )
    foreach ($missing in $r262Missing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R262_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R262_SPARSE_CI_FAIL_OPEN ' + $missing) }
    }
    $disabled = $nativeFixture.Replace(
        $r262Step,
        ($r262Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R262_SPARSE_DISABLED_STEP_ACCEPTED' }
    Write-Output 'R262_SPARSE_NATIVE_CI_NEGATIVES_PASS cases=9'
    # R264: require one real, enabled native VM test and four exact witnesses.
    $r264Step = '      - name: R264 Windows sparse virtual memory ownership differential'
    $r264Missing = @(
        $r264Step
        '          $vm = @(& cargo.exe test --locked --offline --test sparse_vm -- --nocapture --test-threads=1)'
        '            throw ''R264_SPARSE_VM_NATIVE_CI_FAILED'''
        'R264_VIRTUAL_RESERVE_SELECTIVE_COMMIT_PASS reserved=201326592 committed=8192'
        'R264_PRECOMMIT_FAIL_CLOSED_PASS negatives=7'
        'R264_MALFORMED_RESERVATION_REJECTED cases=5'
        'R264_RELEASE_CYCLES_PASS cycles=32 guest_executed=0'
        '          Write-Output ''R264_SPARSE_VM_NATIVE_CI_PASS cases=4'''
    )
    foreach ($missing in $r264Missing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R264_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R264_NATIVE_CI_FAIL_OPEN ' + $missing) }
    }
    $disabled = $nativeFixture.Replace(
        $r264Step,
        ($r264Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R264_NATIVE_CI_DISABLED_ACCEPTED' }
    Write-Output 'R264_NATIVE_CI_NEGATIVES_PASS cases=9'
    # R266: intentionally corrupt each required native witness or CI control.
    $r266Step = '      - name: R266 sparse PE raw-byte Win32 read-only differential'
    $r266Missing = @(
        $r266Step
        '          $rawPages = @(& cargo.exe test --locked --offline --test sparse_raw_pages -- --nocapture --test-threads=1)'
        '            throw ''R266_NATIVE_RAW_PAGE_CI_FAILED'''
        'R266_RAW_PAGE_ORACLE_PASS reserved=201326592 committed=12288 pages=3 guest_executed=0'
        'R266_FILE_METADATA_NEGATIVES_PASS cases=5'
        'R266_PAGE_PRECOMMIT_NEGATIVES_PASS cases=7'
        'R266_PAGE_COPY_RELEASE_PASS cycles=64 guest_executed=0'
        '          Write-Output ''R266_NATIVE_RAW_PAGE_CI_PASS cases=4'''
    )
    foreach ($missing in $r266Missing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R266_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R266_NATIVE_CI_FAIL_OPEN ' + $missing) }
    }
    $disabledR266 = $nativeFixture.Replace(
        $r266Step,
        ($r266Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabledR266 } catch { $caught = $true }
    if (-not $caught) { throw 'R266_NATIVE_CI_DISABLED_ACCEPTED' }
    Write-Output 'R266_NATIVE_CI_NEGATIVES_PASS cases=9'
    # R268: mutation check includes direct native command, three independent
    # evidence markers, guard throw, success receipt and disabled-step bypass.
    $r268Step = '      - name: R268 exact PE Win64 six-argument indirect IAT differential'
    $r268Missing = @(
        $r268Step
        '          $sixArgs = @(& cargo.exe test --locked --offline --test six_arg_import -- --nocapture --test-threads=1)'
        'R268_SIX_ARG_IAT_NATIVE_PASS cases=10'
        'R268_SIX_ARG_MUTANTS_REJECTED cases=12'
        'R268_SIX_ARG_LIFETIME_PASS iterations=32'
        '            throw ''R268_SIX_ARG_NATIVE_CI_FAILED'''
        '          Write-Output ''R268_SIX_ARG_CI_PASS cases=3'''
    )
    foreach ($missing in $r268Missing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R268_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R268_NATIVE_CI_FAIL_OPEN ' + $missing) }
    }
    $disabledR268 = $nativeFixture.Replace(
        $r268Step,
        ($r268Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabledR268 } catch { $caught = $true }
    if (-not $caught) { throw 'R268_NATIVE_CI_DISABLED_ACCEPTED' }
    Write-Output 'R268_NATIVE_CI_NEGATIVES_PASS cases=8'
    # R269: a green test must not pass from a broader wildcard or
    # from a different count sharing the original numeric prefix.
    $exactR268Witness = '($sixArgs -cnotcontains ''test r268_six_win64_arguments_survive_indirect_iat_call ... R268_SIX_ARG_IAT_NATIVE_PASS cases=10'')'
    if (-not $nativeFixture.Contains($exactR268Witness)) { throw 'R269_EXACT_FIXTURE_DRIFT' }
    foreach ($weakened in @(
        '($sixArgs -cnotcontains ''test r268_six_win64_arguments_survive_indirect_iat_call ... R268_SIX_ARG_IAT_NATIVE_PASS cases=100'')',
        '(($sixArgs -join [Environment]::NewLine) -notlike ''*R268_SIX_ARG_IAT_NATIVE_PASS cases=10*'')'
    )) {
        $mutant = $nativeFixture.Replace($exactR268Witness, $weakened)
        $caught = $false
        try { Assert-NativeCi $mutant } catch {
            $caught = $_.Exception.Message -like 'R269_NATIVE_CI_EXACT_WITNESS_MISSING *'
        }
        if (-not $caught) { throw 'R269_EXACT_WITNESS_FAIL_OPEN' }
    }
    Write-Output 'R269_EXACT_WITNESS_NEGATIVES_PASS cases=2'
    # R269: exact command, three outcome markers, exit guard and disabled
    # step are all tested as independent contract-breaking mutations.
    $r269Step = '      - name: R269 fixed PE owned Win64 thread IAT differential'
    $r269Missing = @(
        $r269Step
        '          $ownedThread = @(& cargo.exe test --locked --offline --test owned_thread_import -- --nocapture --test-threads=1)'
        'R269_GUEST_IAT_OWNED_THREAD_PASS cases=4'
        'R269_GUEST_IAT_NEGATIVES_PASS cases=15'
        'R269_GUEST_IAT_THREAD_LIFETIME_PASS iterations=32'
        '            throw ''R269_OWNED_THREAD_IAT_CI_FAILED'''
        '          Write-Output ''R269_OWNED_THREAD_IAT_NATIVE_CI_PASS cases=3'''
    )
    foreach ($missing in $r269Missing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R269_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R269_NATIVE_CI_FAIL_OPEN ' + $missing) }
    }
    $disabledR269 = $nativeFixture.Replace(
        $r269Step,
        ($r269Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabledR269 } catch { $caught = $true }
    if (-not $caught) { throw 'R269_NATIVE_CI_DISABLED_ACCEPTED' }
    Write-Output 'R269_NATIVE_CI_NEGATIVES_PASS cases=8'
    # R269: native fault marker cannot become a PASS through a disabled step,
    # missing command, absent witness or removed top-level throw.
    $r269GpuStep = '      - name: R269 native GPU failure witness differential'
    $r269GpuMissing = @(
        $r269GpuStep
        '          $fault = @(& cargo.exe test --locked --offline --test r256_gpu_fence_trace r269_native_gpu_failure_cannot_hide_behind_complete_success_receipt -- --exact --nocapture --test-threads=1)'
        'R269_GPU_FAULT_WITNESS_NEGATIVES_PASS cases=10'
        '            throw ''R269_NATIVE_GPU_FAULT_CI_FAILED'''
        '          Write-Output ''R269_NATIVE_GPU_FAULT_CI_PASS'''
    )
    foreach ($missing in $r269GpuMissing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R269_GPU_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R269_NATIVE_GPU_FAULT_CI_FAIL_OPEN ' + $missing) }
    }
    $r269GpuDisabled = $nativeFixture.Replace(
        $r269GpuStep,
        ($r269GpuStep + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $r269GpuDisabled } catch { $caught = $true }
    if (-not $caught) { throw 'R269_NATIVE_GPU_FAULT_CI_DISABLED_ACCEPTED' }
    Write-Output 'R269_NATIVE_GPU_FAULT_CI_NEGATIVES_PASS cases=6'
    # R242 test-first: static native CI gates must reject PowerShell early success
    # even when the required command remains as source text in its named step.
    $r242Transfers = @(
        @{ Name = 'before-exit'; Statement = '          exit 0'; After = $false }
        @{ Name = 'nested-if'; Statement = '          if ($true) { exit 0 }'; After = $false }
        @{ Name = 'semicolon-exit'; Statement = '          $null = 1; exit 0'; After = $false }
        @{ Name = 'before-return'; Statement = '          return'; After = $false }
        @{ Name = 'nested-return'; Statement = '          if ($true) { return }'; After = $false }
        @{ Name = 'after-command'; Statement = '          exit 0'; After = $true }
        @{ Name = 'masked-if'; Statement = '          if ($LASTEXITCODE -ne 0) { exit 0 }'; After = $true }
    )
    $r242Rejected = 0
    foreach ($case in $r242Transfers) {
        $replacement = if ($case.After) { $r236Command + [Environment]::NewLine + $case.Statement } else { $case.Statement + [Environment]::NewLine + $r236Command }
        $mutant = $nativeFixture.Replace($r236Command, $replacement)
        if ($mutant -ceq $nativeFixture) { throw 'R242_NATIVE_FIXTURE_NOT_MUTATED' }
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $_.Exception.Message -like 'R242_NATIVE_SCRIPT_EARLY_SUCCESS *' }
        if (-not $caught) { throw ('R242_NATIVE_CONTROL_TRANSFER_ACCEPTED case=' + $case.Name) }
        $r242Rejected++
    }
    # Source strings containing exit/return are not PowerShell control transfers.
    $r242Safe = $nativeFixture.Replace($r236Command, ('          Write-Output ''literal exit 0 and return''' + [Environment]::NewLine + $r236Command))
    Assert-NativeCi $r242Safe
    Write-Output ('R242_NATIVE_AST_CONTROL_TRANSFER_REJECTED cases=' + $r242Rejected + ' literal_control=1')
    # R244 RED: a required command must be a top-level executable assignment.
    # Raw text and a parsed script without exit/return do not establish reachability.
    $r244Mutants = @(
        @{ Name = 'false-branch'; Code = ('          if ($false) {' + [Environment]::NewLine + $r236Command + [Environment]::NewLine + '          }') }
        @{ Name = 'inert-here-string'; Code = ("          `$unused = @'" + [Environment]::NewLine + $r236Command + [Environment]::NewLine + "          '@") }
        @{ Name = 'unused-function'; Code = ('          function NeverCalled {' + [Environment]::NewLine + $r236Command + [Environment]::NewLine + '          }') }
    )
    $r244Rejected = 0
    foreach ($case in $r244Mutants) {
        $mutant = $nativeFixture.Replace($r236Command, $case.Code)
        if ($mutant -ceq $nativeFixture) { throw 'R244_MUTANT_NOT_APPLIED' }
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $_.Exception.Message -like 'R244_NATIVE_REQUIRED_COMMAND_NOT_TOPLEVEL *' }
        if (-not $caught) { throw ('R244_NATIVE_UNREACHABLE_COMMAND_ACCEPTED case=' + $case.Name) }
        $r244Rejected++
    }
    # Control: the original fixture must retain a real top-level invocation.
    Assert-NativeCi $nativeFixture
    Write-Output ('R244_NATIVE_TOPLEVEL_COMMAND_REJECTED cases=' + $r244Rejected + ' positive=1')
    # Both controls must be rejected by Assert-NativeCi, not merely mentioned.
    $r244Marker = "              'R244_FAIL_CLOSED_DIFFERENTIAL_PASS negatives=4 positive=1',"
    $without = $nativeFixture.Replace($r244Marker, '')
    if ($without -ceq $nativeFixture) { throw 'R244_FIXTURE_MARKER_MISSING' }
    $caught = $false
    try { Assert-NativeCi $without } catch { $caught = $true }
    if (-not $caught) { throw 'R244_REMOVED_MARKER_ACCEPTED' }
    $moved = $without.Replace('      - name: Rust format',
                              ($r244Marker + [Environment]::NewLine + '      - name: Rust format'))
    $caught = $false
    try { Assert-NativeCi $moved } catch { $caught = $true }
    if (-not $caught) { throw 'R244_CROSS_STEP_MARKER_ACCEPTED' }
    Write-Output 'R244_NATIVE_CI_MARKER_NEGATIVES_PASS cases=2'
    # R246 test-first: the required native command must not be skipped by an
    # implicit loop control transfer which can exit pwsh successfully.
    $r246Cases = @(
        @{ Name = 'before-break'; Statement = '          break'; After = $false }
        @{ Name = 'before-continue'; Statement = '          continue'; After = $false }
        @{ Name = 'nested-break'; Statement = '          if ($true) { break }'; After = $false }
        @{ Name = 'nested-continue'; Statement = '          if ($true) { continue }'; After = $false }
        @{ Name = 'after-break'; Statement = '          break'; After = $true }
        @{ Name = 'after-continue'; Statement = '          continue'; After = $true }
    )
    $r246Rejected = 0
    foreach ($case in $r246Cases) {
        $replacement = if ($case.After) {
            $r236Command + [Environment]::NewLine + $case.Statement
        } else {
            $case.Statement + [Environment]::NewLine + $r236Command
        }
        $mutant = $nativeFixture.Replace($r236Command, $replacement)
        if ($mutant -ceq $nativeFixture) { throw 'R246_NATIVE_FIXTURE_NOT_MUTATED' }
        $caught = $false
        try { Assert-NativeCi $mutant } catch {
            $caught = $_.Exception.Message -like 'R246_NATIVE_SCRIPT_EARLY_TRANSFER *'
        }
        if (-not $caught) { throw ('R246_NATIVE_CONTROL_TRANSFER_ACCEPTED case=' + $case.Name) }
        $r246Rejected++
    }
    $r246Safe = $nativeFixture.Replace($r236Command, (
        '          Write-Output ''literal break continue''' + [Environment]::NewLine + $r236Command))
    Assert-NativeCi $r246Safe
    Write-Output ('R246_NATIVE_BREAK_CONTINUE_REJECTED cases=' + $r246Rejected + ' literal_control=1')
    Write-Output 'R235_CI_BINDING_NEGATIVES_PASS cases=15'
    Write-Output 'R230_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=9'
    Write-Output 'R233_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=11'
    Write-Output 'R234_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=13'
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

        '(?m)^          \$probe = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r257-victory-live\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$'
        '(?m)^      - name: R264 public API-set loader first-gap differential$'
        '(?m)^          \$apiSetProbe = @\(& cargo\.exe test --locked --offline --test import_contracts r264_ -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R263 bounded first-gap host export name differential$'
        '(?m)^          \$hostProbe = @\(& cargo\.exe test --locked --offline --test import_contracts r26 -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R261 bounded live DXGI telemetry differential$'
        '(?m)^          \$live = @\(& cargo\.exe test --locked --offline --test r256_gpu_fence_trace r261_ -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R262 sparse PE image header-only native differential$'
        '(?m)^          \$sparse = @\(& cargo\.exe test --locked --offline --test sparse_layout -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R264 Windows sparse virtual memory ownership differential$'
        '(?m)^          \$vm = @\(& cargo\.exe test --locked --offline --test sparse_vm -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R266 sparse PE raw-byte Win32 read-only differential$'
        '(?m)^          \$rawPages = @\(& cargo\.exe test --locked --offline --test sparse_raw_pages -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R268 exact PE Win64 six-argument indirect IAT differential$'
        '(?m)^          \$sixArgs = @\(& cargo\.exe test --locked --offline --test six_arg_import -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R269 fixed PE owned Win64 thread IAT differential$'
        '(?m)^          \$ownedThread = @\(& cargo\.exe test --locked --offline --test owned_thread_import -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R269 native GPU failure witness differential$'
        '(?m)^          \$fault = @\(& cargo\.exe test --locked --offline --test r256_gpu_fence_trace r269_native_gpu_failure_cannot_hide_behind_complete_success_receipt -- --exact --nocapture --test-threads=1\)$'
        '(?m)^      - name: R258 bounded WER fail-fast signature differential$'
        '(?m)^      - name: R260 bounded x64 minidump and CLI differential$'
        '(?m)^          \$wer = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r258-wer-crash\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$'
        '(?m)^      - name: R255 source-bound import contract audit differential$'
        '(?m)^          \$audit = @\(& cargo\.exe test --locked --offline --test import_contracts -- --nocapture --test-threads=1\)$'
        '(?m)^      - name: R255 first-uncovered import-coordinate differential$'
        '(?m)^          \$uncovered = @\(& cargo\.exe test --locked --offline --test import_symbols r255_first_non_candidate_location_is_redacted_and_never_admits_guest_code -- --exact --nocapture --test-threads=1\)$'
        '(?m)^      - name: R253 first-hop redacted import coverage differential$'
        '(?m)^          \$firstHop = @\(& cargo\.exe test --locked --offline --test import_symbols r253_first_hop_coverage_is_redacted_and_never_admits_guest_execution -- --exact --nocapture --test-threads=1\)$'
        '(?m)^      - name: R250 native Win64 virtual unwind and SDK layout oracle$',
        '(?m)^          \$layout = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r250-win64-context-layout\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$',
        '(?m)^          \$native = @\(& cargo\.exe test --locked --offline --test import_bridge r250_cli_reconstructs_native_prolog_body_and_epilog -- --nocapture --test-threads=1\)$',
        '(?m)^  windows-native:$',
        '(?m)^    needs: publication-policy$'
        '(?m)^    runs-on: windows-2022$'
        '(?m)^      - name: Exact native source identity$'
        '(?m)^      - name: Rust format$'
        '(?m)^      - name: Strict Rust Clippy$'
        '(?m)^      - name: Native Rust regression tests$'
        '(?m)^      - name: Cross-format Git blob SHA-1 and SHA-256$'
        '(?m)^      - name: Native executable build$'
        '(?m)^      - name: R285 source-bound native metadata CLI admission$'
        '(?m)^          \$coverage = @\(& \$exe coverage \$exe\)$'
        '(?m)^          \$triage = @\(& \$exe triage \$exe\)$'
        '(?m)^          Write-Output ''R285_NATIVE_CLI_SOURCE_BOUNDARY_PASS positives=2 negatives=1''$'
        '(?m)^      - name: R288 fail-closed owner admission mutation negative$'
        '(?m)^          pwsh -NoProfile -NonInteractive -File \./tests/r288-owner-title-admission\.ps1$'
        '(?m)^          if \(\$LASTEXITCODE -ne 0\) \{ throw ''R288_OWNER_ADMISSION_MUTATION_FAILED'' \}$'
        '(?m)^          Write-Output ''R288_OWNER_ADMISSION_MUTATION_CI_PASS''$'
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
        '(?m)^          \$budgetResults = @\(& cargo\.exe test --locked --offline --test work_budget -- --nocapture --test-threads=1\)$',
        '(?m)^      - name: R236 native DXGI budget ABI selftest$',
        '(?m)^          \$observedDxgi = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r236-dxgi-budget\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$',
        '(?m)^      - name: R237 changing DXGI budget admission differential$',
        '(?m)^          \$dynamicResults = @\(& cargo\.exe test --locked --offline --test dxgi_admission -- --nocapture --test-threads=1\)$',
        '(?m)^      - name: R240 native D3D12 copy fence selftest$',
        '(?m)^          \$d3d12Results = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r240-d3d12-lifetime\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$',
        '(?m)^      - name: R271 DXIL source-keyed precompile cache differential$',
        '(?m)^          \$cacheResults = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r271-precompile-cache\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$',
        '(?m)^      - name: R259 native DXIL compute selftest$',
        '(?m)^          \$computeResults = @\(& pwsh -NoProfile -NonInteractive -File \./tests/r259-dxil-compute\.ps1 -RepoRoot \$env:GITHUB_WORKSPACE\)$'
    )
    foreach ($pattern in $required) {
        if ($nativeJob.Value -cnotmatch $pattern) { throw ('R211_NATIVE_CI_INCOMPLETE ' + $pattern) }
    }
    # The four cargo gates must run the exact commands, not an inert step name.
    foreach ($gate in @(
        @{ Name = 'Rust format'; Run = 'cargo fmt --all -- --check' }
        @{ Name = 'Strict Rust Clippy'; Run = 'cargo clippy --workspace --all-targets --locked -- -D warnings' }
        @{ Name = 'Native Rust regression tests'; Run = 'cargo test --workspace --locked -- --test-threads=1' }
        @{ Name = 'Native executable build'; Run = 'cargo build --workspace --locked' }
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
        @{ Name = 'R236 native DXGI budget ABI selftest'; Run = '          $observedDxgi = @(& pwsh -NoProfile -NonInteractive -File ./tests/r236-dxgi-budget.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R237 changing DXGI budget admission differential'; Run = '          $dynamicResults = @(& cargo.exe test --locked --offline --test dxgi_admission -- --nocapture --test-threads=1)' }
        @{ Name = 'R240 native D3D12 copy fence selftest'; Run = '          $d3d12Results = @(& pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R271 DXIL source-keyed precompile cache differential'; Run = '          $cacheResults = @(& pwsh -NoProfile -NonInteractive -File ./tests/r271-precompile-cache.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R259 native DXIL compute selftest'; Run = '          $computeResults = @(& pwsh -NoProfile -NonInteractive -File ./tests/r259-dxil-compute.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R250 native Win64 virtual unwind and SDK layout oracle'; Run = '          $layout = @(& pwsh -NoProfile -NonInteractive -File ./tests/r250-win64-context-layout.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R250 native Win64 virtual unwind and SDK layout oracle'; Run = '          $native = @(& cargo.exe test --locked --offline --test import_bridge r250_cli_reconstructs_native_prolog_body_and_epilog -- --nocapture --test-threads=1)' }
        @{ Name = 'R253 first-hop redacted import coverage differential'; Run = '          $firstHop = @(& cargo.exe test --locked --offline --test import_symbols r253_first_hop_coverage_is_redacted_and_never_admits_guest_execution -- --exact --nocapture --test-threads=1)' }
        @{ Name = 'R255 first-uncovered import-coordinate differential'; Run = '          $uncovered = @(& cargo.exe test --locked --offline --test import_symbols r255_first_non_candidate_location_is_redacted_and_never_admits_guest_code -- --exact --nocapture --test-threads=1)' }
        @{ Name = 'R255 source-bound import contract audit differential'; Run = '          $audit = @(& cargo.exe test --locked --offline --test import_contracts -- --nocapture --test-threads=1)' }
        @{ Name = 'R257 read-only external runtime observer selftest'; Run = '          $probe = @(& pwsh -NoProfile -NonInteractive -File ./tests/r257-victory-live.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R264 public API-set loader first-gap differential'; Run = '          $apiSetProbe = @(& cargo.exe test --locked --offline --test import_contracts r264_ -- --nocapture --test-threads=1)' }
        @{ Name = 'R263 bounded first-gap host export name differential'; Run = '          $hostProbe = @(& cargo.exe test --locked --offline --test import_contracts r26 -- --nocapture --test-threads=1)' }
        @{ Name = 'R261 bounded live DXGI telemetry differential'; Run = '          $live = @(& cargo.exe test --locked --offline --test r256_gpu_fence_trace r261_ -- --nocapture --test-threads=1)' }
        @{ Name = 'R262 sparse PE image header-only native differential'; Run = '          $sparse = @(& cargo.exe test --locked --offline --test sparse_layout -- --nocapture --test-threads=1)' }
        @{ Name = 'R264 Windows sparse virtual memory ownership differential'; Run = '          $vm = @(& cargo.exe test --locked --offline --test sparse_vm -- --nocapture --test-threads=1)' }
        @{ Name = 'R266 sparse PE raw-byte Win32 read-only differential'; Run = '          $rawPages = @(& cargo.exe test --locked --offline --test sparse_raw_pages -- --nocapture --test-threads=1)' }
        @{ Name = 'R268 exact PE Win64 six-argument indirect IAT differential'; Run = '          $sixArgs = @(& cargo.exe test --locked --offline --test six_arg_import -- --nocapture --test-threads=1)' }
        @{ Name = 'R269 fixed PE owned Win64 thread IAT differential'; Run = '          $ownedThread = @(& cargo.exe test --locked --offline --test owned_thread_import -- --nocapture --test-threads=1)' }
        @{ Name = 'R269 native GPU failure witness differential'; Run = '          $fault = @(& cargo.exe test --locked --offline --test r256_gpu_fence_trace r269_native_gpu_failure_cannot_hide_behind_complete_success_receipt -- --exact --nocapture --test-threads=1)' }
        @{ Name = 'R258 bounded WER fail-fast signature differential'; Run = '          $wer = @(& pwsh -NoProfile -NonInteractive -File ./tests/r258-wer-crash.ps1 -RepoRoot $env:GITHUB_WORKSPACE)' }
        @{ Name = 'R260 bounded x64 minidump and CLI differential'; Run = '          $dump = @(& cargo.exe test --locked --offline --test minidump_fault -- --nocapture --test-threads=1)' }
    )) {
        $stepPattern = '(?ms)^      - name: ' + [regex]::Escape($gate.Name) + '\n.*?(?=^      - name:|\z)'
        $step = [regex]::Match($nativeJob.Value, $stepPattern)
        $runPattern = '(?m)^      - name: ' + [regex]::Escape($gate.Name) + '\n        shell: pwsh\n        run: \|\n          \$ErrorActionPreference = ''Stop''$'
        $commandPattern = '(?m)^' + [regex]::Escape($gate.Run) + '$'
        if (-not $step.Success -or $step.Value -cnotmatch $runPattern -or $step.Value -cnotmatch $commandPattern) {
            throw ('R235_NATIVE_STEP_COMMAND_MISPLACED ' + $gate.Name)
        }
        # R242: parse the actual PowerShell run block, not YAML text. A required
        # command being present does not imply it will execute before an exit.
        $marker = "        run: |`n"
        $markerAt = $step.Value.IndexOf($marker, [StringComparison]::Ordinal)
        if ($markerAt -lt 0) { throw ('R242_NATIVE_RUN_BLOCK_MISSING ' + $gate.Name) }
        $payload = $step.Value.Substring($markerAt + $marker.Length)
        $body = [System.Collections.Generic.List[string]]::new()
        foreach ($line in ($payload -split "`n")) {
            if ($line.StartsWith('          ')) {
                [void]$body.Add($line.Substring(10))
            } elseif ([string]::IsNullOrWhiteSpace($line)) {
                [void]$body.Add('')
            } else {
                break # A dedented YAML comment or next property ends the script.
            }
        }
        $tokens = $null
        $parseErrors = $null
        $scriptAst = [System.Management.Automation.Language.Parser]::ParseInput(
            ($body -join "`n"), [ref]$tokens, [ref]$parseErrors)
        if (@($parseErrors).Count -ne 0) {
            throw ('R242_NATIVE_RUN_SCRIPT_UNPARSEABLE ' + $gate.Name + ' reason=' +
                   (@($parseErrors | ForEach-Object { $_.Message }) -join ' | '))
        }
        $transfers = @($scriptAst.FindAll({
            param($node)
            ($node -is [System.Management.Automation.Language.ExitStatementAst]) -or
            ($node -is [System.Management.Automation.Language.ReturnStatementAst])
        }, $true))
        if ($transfers.Count -ne 0) {
            throw ('R242_NATIVE_SCRIPT_EARLY_SUCCESS ' + $gate.Name +
                   ' line=' + $transfers[0].Extent.StartLineNumber)
        }
        # R246: bare break/continue may end a PowerShell step with exit 0.
        # Reject such control transfers, including nested scriptblocks, in
        # these required native CI steps before checking direct command shape.
        $earlyTransfers = @($scriptAst.FindAll({
            param($node)
            ($node -is [System.Management.Automation.Language.BreakStatementAst]) -or
            ($node -is [System.Management.Automation.Language.ContinueStatementAst])
        }, $true))
        if ($earlyTransfers.Count -ne 0) {
            throw ('R246_NATIVE_SCRIPT_EARLY_TRANSFER ' + $gate.Name +
                   ' line=' + $earlyTransfers[0].Extent.StartLineNumber)
        }
        # R271: a top-level native exit + four exact test witnesses must
        # fail closed before reporting a shader precompile success.
        if ($gate.Name -ceq 'R271 DXIL source-keyed precompile cache differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                $_.Extent.Text.Contains('R271_PRECOMPILE_NATIVE_CI_FAILED')
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R271_PRECOMPILE_NATIVE_CI_FAILED')) {
                throw 'R271_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            foreach ($token in @('$LASTEXITCODE', '$cacheResults', '-cnotcontains',
                'R271_DXIL_PRECOMPILE_HIT_MISS_PASS cases=2',
                'R271_DXIL_PRECOMPILE_NO_REWRITE_PASS',
                'R271_DXIL_PRECOMPILE_INVALIDATION_PASS cases=3',
                'R271_DXIL_PRECOMPILE_NEGATIVES_PASS cases=4',
                'R272_SOURCE_PREPROCESSOR_NEGATIVES_PASS cases=2',
                'R279_DXIL_FORGED_DIGEST_MAGIC_NEGATIVE_PASS cases=1',
                'R280_DXBC_CONTAINER_SIZE_NEGATIVE_PASS cases=1',
                'R284_DXBC_PART_BOUNDS_NEGATIVES_PASS cases=2',
                'R285_DXBC_PART_SPAN_NEGATIVES_PASS cases=2',
                'R271_OWNED_TEST_SCRATCH_CLEANED')) {
                if (-not $condition.Contains($token)) {
                    throw ('R271_NATIVE_CI_GUARD_MISSING ' + $token)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R271_PRECOMPILE_NATIVE_CI_PASS'$") {
                throw 'R271_NATIVE_CI_SUCCESS_WITNESS_MISSING'
            }
        }
        # R244: a matching YAML source line is not an executable command.
        # The invocation must be one direct statement of this step's script.
        # Reject unreachable if/function bodies and text inside here-strings.
        $directCalls = @($scriptAst.EndBlock.Statements | Where-Object {
            ($_ -is [System.Management.Automation.Language.AssignmentStatementAst]) -and
            ($_.Extent.Text.Trim() -ceq $gate.Run.Trim())
        })
        if ($directCalls.Count -ne 1) {
            throw ('R244_NATIVE_REQUIRED_COMMAND_NOT_TOPLEVEL ' + $gate.Name)
        }
        if ($gate.Name -ceq 'R253 first-hop redacted import coverage differential') {
            $marker = 'R253_FIRST_HOP_REDACTED_CANDIDATE_PASS positives=1 negatives=2'
            $conditions = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains($marker))
            })
            if ($conditions.Count -ne 1 -or
                -not $conditions[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -or
                -not $conditions[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -or
                $conditions[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $conditions[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $conditions[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R253_NATIVE_FIRST_HOP_ORACLE_FAILED')) {
                throw 'R253_NATIVE_WITNESS_NOT_FAIL_CLOSED'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R253_FIRST_HOP_NATIVE_CI_PASS'$") {
                throw 'R253_NATIVE_SUCCESS_MARKER_MISSING'
            }
        }
        # R257 external process observer: CI must execute synthetic tests.
        # Missing child test or its witness is a failure, not advisory output.
        if ($gate.Name -ceq 'R257 read-only external runtime observer selftest') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R257_OBSERVER_CI_SELFTEST_FAILED'))
            })
            if ($guards.Count -ne 1 -or
                $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                -not ($guards[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('$probe') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R257_NATIVE_OBSERVER_CONTRACT_PASS cases=5')) -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R257_OBSERVER_CI_NOT_FAIL_CLOSED'
            }
        }
        if ($gate.Name -ceq 'R255 first-uncovered import-coordinate differential') {
            $marker = 'R255_FIRST_NON_CANDIDATE_DIFFERENTIAL_PASS cases=5'
            $conditions = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains($marker))
            })
            if ($conditions.Count -ne 1 -or
                -not $conditions[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -or
                -not $conditions[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -or
                $conditions[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $conditions[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $conditions[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R255_NATIVE_FIRST_DIFFERENCE_FAILED')) {
                throw 'R255_NATIVE_WITNESS_NOT_FAIL_CLOSED'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R255_FIRST_UNCOVERED_NATIVE_CI_PASS'$") {
                throw 'R255_NATIVE_SUCCESS_MARKER_MISSING'
            }
        }
        # R258: WER parser uses synthetic input only. Require a checked,
        # top-level child-process exit and the exact bounded report witness.
        if ($gate.Name -ceq 'R258 bounded WER fail-fast signature differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R258_WER_CI_DIFFERENTIAL_FAILED'))
            })
            if ($guards.Count -ne 1 -or
                $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                -not ($guards[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('$wer') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R258_NATIVE_WER_CONTRACT_PASS cases=9')) -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R258_WER_NATIVE_CI_NOT_FAIL_CLOSED'
            }
        }
        # R261: the actual native Rust test must emit two assertions and
        # its failure must be a top-level throw, not advisory stdout.
        if ($gate.Name -ceq 'R261 bounded live DXGI telemetry differential') {
            $conditions = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R261_GPU_LIVE_CI_FAILED'))
            })
            if ($conditions.Count -ne 1 -or
                $conditions[0].Clauses.Count -ne 1 -or
                $null -ne $conditions[0].ElseClause -or
                -not ($conditions[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -and
                      $conditions[0].Clauses[0].Item1.Extent.Text.Contains('$live') -and
                      $conditions[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $conditions[0].Clauses[0].Item1.Extent.Text.Contains('R261_LIVE_DXGI_FIELDS_REJECTED cases=4') -and
                      $conditions[0].Clauses[0].Item1.Extent.Text.Contains('R261_LIVE_OVERBUDGET_ALLOWED cases=1')) -or
                $conditions[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $conditions[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R261_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R261_GPU_LIVE_NATIVE_CI_PASS'$") {
                throw 'R261_NATIVE_SUCCESS_MARKER_MISSING'
            }
        }
        # R264: public API-set lookup is advisory only. Require actual native
        # execution, exact witnesses and a top-level fail-closed throw.
        if ($gate.Name -ceq 'R264 public API-set loader first-gap differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R264_APISET_NATIVE_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R264_APISET_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            foreach ($requiredToken in @('$LASTEXITCODE', '$apiSetProbe', '-notlike',
                'R264_SINGLE_SCAN_FIRST_GAP_PASS',
                'R264_APISET_LOADER_NAME_ONLY_PASS',
                'R264_V110_PUBLIC_APISET_LOADER_PASS',
                'R264_APISET_CASE_MODULE_ORDINAL_NEGATIVES_PASS cases=4',
                'R264_CORRUPT_IAT_NO_PARTIAL_OBSERVATION_PASS')) {
                if (-not $condition.Contains($requiredToken)) {
                    throw ('R264_APISET_NATIVE_CI_GUARD_MISSING ' + $requiredToken)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R264_APISET_NATIVE_CI_PASS'$") {
                throw 'R264_APISET_NATIVE_CI_SUCCESS_MARKER_MISSING'
            }
        }
        # R263: required native host-name probe must actually execute, fail on
        # child nonzero or any missing positive/negative witness, and throw.
        if ($gate.Name -ceq 'R263 bounded first-gap host export name differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R263_HOST_NAME_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R263_NATIVE_HOST_NAME_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            foreach ($requiredToken in @('$LASTEXITCODE', '$hostProbe', '-notlike',
                'R263_PUBLIC_HOST_NAME_ONLY_PASS',
                'R263_WRONG_CASE_MODULE_ORDINAL_REJECTED cases=3',
                'R263_LATE_CORRUPT_IAT_NO_RECEIPT_PASS',
                'R264_SINGLE_VALIDATED_IMPORT_PASS',
                'R264_LATE_INVALID_IAT_NO_ADVISORY_PASS')) {
                if (-not $condition.Contains($requiredToken)) {
                    throw ('R263_NATIVE_HOST_NAME_GUARD_MISSING ' + $requiredToken)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R263_FIRST_GAP_HOST_NAME_CI_PASS'$") {
                throw 'R263_NATIVE_HOST_NAME_SUCCESS_MARKER_MISSING'
            }
        }
        # R260: checked native x64 synthetic dump/CLI test must execute.
        # Validate an enabled top-level native child exit and all three
        # independent witness markers; YAML text alone is insufficient.
        if ($gate.Name -ceq 'R260 bounded x64 minidump and CLI differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R260_MINIDUMP_CI_DIFFERENTIAL_FAILED'))
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R260_MINIDUMP_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            foreach ($requiredMarker in @('$LASTEXITCODE', '$dump', '-notlike',
                'R260_MINIDUMP_SYNTHETIC_PASS cases=9 negatives=8',
                'R260_MINIDUMP_CLI_ROUNDTRIP_PASS',
                'R260_MINIDUMP_CLI_BAD_MAGIC_REJECTED_PASS')) {
                if (-not $condition.Contains($requiredMarker)) {
                    throw ('R260_MINIDUMP_NATIVE_GUARD_MISSING ' + $requiredMarker)
                }
            }
        }
        # R266: source-bind native raw-page materialization to four exact
        # hardware-executed witnesses and a top-level failure guard.
        if ($gate.Name -ceq 'R266 sparse PE raw-byte Win32 read-only differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R266_NATIVE_RAW_PAGE_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or
                $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                -not ($guards[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('$rawPages') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R266_RAW_PAGE_ORACLE_PASS reserved=201326592 committed=12288 pages=3 guest_executed=0') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R266_FILE_METADATA_NEGATIVES_PASS cases=5') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R266_PAGE_PRECOMMIT_NEGATIVES_PASS cases=7') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R266_PAGE_COPY_RELEASE_PASS cycles=64 guest_executed=0')) -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R266_NATIVE_RAW_PAGE_CI_FAILED')) {
                throw 'R266_NATIVE_RAW_PAGE_CI_NOT_FAIL_CLOSED'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R266_NATIVE_RAW_PAGE_CI_PASS cases=4'$") {
                throw 'R266_NATIVE_RAW_PAGE_CI_WITNESS_MISSING'
            }
        }
        # R268: machine-code Win64 six-argument native execution must be
        # top-level, exit-checked and bound to all three independent witnesses.
        if ($gate.Name -ceq 'R268 exact PE Win64 six-argument indirect IAT differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R268_SIX_ARG_NATIVE_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R268_SIX_ARG_NATIVE_CI_FAILED')) {
                throw 'R268_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            # Exact harness lines, not wildcard substrings: cases=100 must
            # never satisfy a cases=10 witness on a green cargo invocation.
            foreach ($requiredMarker in @(
                '$LASTEXITCODE -ne 0',
                '($sixArgs -cnotcontains ''test r268_six_win64_arguments_survive_indirect_iat_call ... R268_SIX_ARG_IAT_NATIVE_PASS cases=10'')',
                '($sixArgs -cnotcontains ''test r268_nonallowlisted_machine_and_import_mutations_are_rejected ... R268_SIX_ARG_MUTANTS_REJECTED cases=12'')',
                '($sixArgs -cnotcontains ''test r268_repeat_native_wx_iat_and_unwind_lifetimes ... R268_SIX_ARG_LIFETIME_PASS iterations=32'')'
            )) {
                if (-not $condition.Contains($requiredMarker)) {
                    throw ('R269_NATIVE_CI_EXACT_WITNESS_MISSING ' + $requiredMarker)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R268_SIX_ARG_CI_PASS cases=3'$") {
                throw 'R268_NATIVE_CI_SUCCESS_MARKER_MISSING'
            }
        }
        # R269: enforce exit and all three witnesses on the same top-level
        # failing branch, not merely a positive marker in a log comment.
        if ($gate.Name -ceq 'R269 fixed PE owned Win64 thread IAT differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R269_OWNED_THREAD_IAT_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R269_OWNED_THREAD_IAT_CI_FAILED')) {
                throw 'R269_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            foreach ($marker in @(
                '$LASTEXITCODE', '$ownedThread', '-notlike',
                'R269_GUEST_IAT_OWNED_THREAD_PASS cases=4',
                'R269_GUEST_IAT_NEGATIVES_PASS cases=15',
                'R269_GUEST_IAT_THREAD_LIFETIME_PASS iterations=32'
            )) {
                if (-not $condition.Contains($marker)) {
                    throw ('R269_NATIVE_CI_REQUIRED_MARKER_MISSING ' + $marker)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R269_OWNED_THREAD_IAT_NATIVE_CI_PASS cases=3'$") {
                throw 'R269_NATIVE_CI_SUCCESS_MARKER_MISSING'
            }
        }
        # R269: native GPU fault evidence must be a top-level, fail-closed
        # test with an exit check and its exact negative witness.
        if ($gate.Name -ceq 'R269 native GPU failure witness differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R269_NATIVE_GPU_FAULT_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R269_NATIVE_GPU_FAULT_CI_FAILED')) {
                throw 'R269_NATIVE_GPU_FAULT_CI_NOT_FAIL_CLOSED'
            }
            $condition = $guards[0].Clauses[0].Item1.Extent.Text
            foreach ($token in @('$LASTEXITCODE', '$fault', '-notlike',
                'R269_GPU_FAULT_WITNESS_NEGATIVES_PASS cases=10')) {
                if (-not $condition.Contains($token)) {
                    throw ('R269_GPU_FAULT_CI_GUARD_MISSING ' + $token)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R269_NATIVE_GPU_FAULT_CI_PASS'$") {
                throw 'R269_GPU_FAULT_CI_WITNESS_MISSING'
            }
        }
        # R264: source-bind all four native OS page-state witnesses to an
        # actual top-level guard that throws on native failure or missing output.
        if ($gate.Name -ceq 'R264 Windows sparse virtual memory ownership differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R264_SPARSE_VM_NATIVE_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or
                $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                -not ($guards[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('$vm') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R264_VIRTUAL_RESERVE_SELECTIVE_COMMIT_PASS reserved=201326592 committed=8192') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R264_PRECOMMIT_FAIL_CLOSED_PASS negatives=7') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R264_MALFORMED_RESERVATION_REJECTED cases=5') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R264_RELEASE_CYCLES_PASS cycles=32 guest_executed=0')) -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R264_SPARSE_VM_NATIVE_CI_FAILED')) {
                throw 'R264_SPARSE_VM_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R264_SPARSE_VM_NATIVE_CI_PASS cases=4'$") {
                throw 'R264_SPARSE_VM_SUCCESS_MARKER_MISSING'
            }
        }
        # R262: the native Rust executable test must run and report four
        # unique observations before a source-bound CI success witness.
        if ($gate.Name -ceq 'R262 sparse PE image header-only native differential') {
            $guards = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R262_SPARSE_NATIVE_CI_FAILED'))
            })
            if ($guards.Count -ne 1 -or
                $guards[0].Clauses.Count -ne 1 -or
                $null -ne $guards[0].ElseClause -or
                -not ($guards[0].Clauses[0].Item1.Extent.Text.Contains('$LASTEXITCODE') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('$sparse') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R262_LARGE_LAYOUT_CLI_PASS') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R262_SPARSE_NEGATIVES_PASS cases=7') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R262_HEADER_ONLY_PLAN_PASS file_virtual=1073741824 header_read_limit=2048') -and
                      $guards[0].Clauses[0].Item1.Extent.Text.Contains('R262_REORDERED_NONOVERLAP_PASS')) -or
                $guards[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $guards[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $guards[0].Clauses[0].Item2.Statements[0].Extent.Text.Contains('R262_SPARSE_NATIVE_CI_FAILED')) {
                throw 'R262_SPARSE_NATIVE_CI_NOT_FAIL_CLOSED'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R262_SPARSE_NATIVE_CI_PASS cases=4'$") {
                throw 'R262_SPARSE_SUCCESS_MARKER_MISSING'
            }
        }
        # R255: audit witnesses must come from one directly executed test,
        # with nonzero native exit or absent result causing a top-level throw.
        if ($gate.Name -ceq 'R255 source-bound import contract audit differential') {
            $r255Markers = @(
                'R253_CONTRACT_FIRST_GAP_CLI_PASS'
                'R253_LATE_INVALID_ORDINAL_NO_PARTIAL_RECEIPT_PASS'
                'R253_DLL_CASE_AND_SYMBOL_CASE_DIFFERENTIAL_PASS'
                'R253_MALFORMED_IAT_NO_PARTIAL_RECEIPT_PASS'
                'R253_SHARED_PARSER_DIFFERENTIAL_PASS positives=2 negatives=2'
                'R256_APISET_BOOST_FIRST_IMPORT_PASS'
                'R256_APISET_CASE_VERSION_DIFFERENTIAL_PASS'
                'R256_ALL_KNOWN_APISET_STILL_NO_BOOT_PASS'
                'R256_APISET_ORDINAL_NO_INFERRED_NAME_PASS'
                'R256_APISET_LATE_INVALID_NO_PARTIAL_REPORT_PASS'
                'R257_APISET_PID_TID_SHARED_FIRST_HOP_PASS'
                'R257_APISET_PID_TID_NEGATIVES_PASS'
            )
            $assignments = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.AssignmentStatementAst]) -and
                ($_.Left.Extent.Text -ceq '$r255ExpectedMarkers')
            })
            if ($assignments.Count -ne 1) { throw 'R255_MARKER_SET_NOT_TOPLEVEL' }
            foreach ($marker in $r255Markers) {
                if (-not $assignments[0].Extent.Text.Contains("'" + $marker + "'")) {
                    throw ('R255_REQUIRED_MARKER_MISSING ' + $marker)
                }
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R256_APISET_TYPED_CONTRACT_CI_PASS cases=5'$") {
                throw 'R256_NATIVE_SUCCESS_MARKER_MISSING'
            }
            if ($step.Value -cnotmatch "(?m)^          Write-Output 'R257_APISET_PID_TID_CI_PASS cases=2'$") {
                throw 'R257_NATIVE_SUCCESS_MARKER_MISSING'
            }
            $nativeExit = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.IfStatementAst]) -and
                ($_.Extent.Text.Contains('R255_IMPORT_CONTRACT_NATIVE_TEST_FAILED'))
            })
            if ($nativeExit.Count -ne 1 -or
                $nativeExit[0].Clauses.Count -ne 1 -or
                $null -ne $nativeExit[0].ElseClause -or
                $nativeExit[0].Clauses[0].Item1.Extent.Text -cnotmatch '\$LASTEXITCODE\s+-ne\s+0' -or
                $nativeExit[0].Clauses[0].Item2.Statements.Count -ne 1 -or
                $nativeExit[0].Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst]) {
                throw 'R255_NATIVE_EXIT_NOT_FAIL_CLOSED'
            }
            $loops = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.ForEachStatementAst]) -and
                ($_.Extent.Text.Contains('foreach ($marker in $r255ExpectedMarkers)'))
            })
            if ($loops.Count -ne 1 -or $loops[0].Body.Statements.Count -ne 1 -or
                $loops[0].Body.Statements[0] -isnot [System.Management.Automation.Language.IfStatementAst]) {
                throw 'R255_MARKER_LOOP_NOT_TOPLEVEL'
            }
            $markerIf = $loops[0].Body.Statements[0]
            if ($markerIf.Clauses.Count -ne 1 -or
                $null -ne $markerIf.ElseClause -or
                -not ($markerIf.Clauses[0].Item1.Extent.Text.Contains('$audit') -and
                      $markerIf.Clauses[0].Item1.Extent.Text.Contains('-notlike') -and
                      $markerIf.Clauses[0].Item1.Extent.Text.Contains('$marker')) -or
                $markerIf.Clauses[0].Item2.Statements.Count -ne 1 -or
                $markerIf.Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $markerIf.Clauses[0].Item2.Statements[0].Extent.Text.Contains('R255_IMPORT_CONTRACT_WITNESS_MISSING')) {
                throw 'R255_MARKER_MISSING_NOT_FAIL_CLOSED'
            }
        }
        # R252: the R250 marker check must run at the top level of the
        # exact R234 native Windows step, after the real integration command.
        if ($gate.Name -ceq 'R234 fixed Win64 synthetic IAT callback differential') {
            $r250Markers = @(
                'R250_TWO_IMPORT_WIN64_ABI_PASS cases=6'
                'R250_TWO_IMPORT_MUTANTS_REJECTED cases=15'
                'R250_CLI_TWO_IMPORT_PASS positives=6 negatives=5'
                'R250_WIN32_HOST_IAT_NATIVE_PASS'
                'R250_HOST_IMPORT_MUTANTS_REJECTED cases=8'
                'R250_WIN32_HOST_IAT_CLI_PASS positives=1 negatives=2'
                'R250_NAMED_PID_HOST_ABI_PASS cases=6 negatives=8'
                'R250_CLI_PID_HOST_IAT_PASS positives=4 negatives=4'
            )
            $assignments = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.AssignmentStatementAst]) -and
                ($_.Left.Extent.Text -ceq '$r250ExpectedMarkers')
            })
            if ($assignments.Count -ne 1) {
                throw 'R252_R250_MARKER_ASSIGNMENT_NOT_TOPLEVEL'
            }
            foreach ($marker in $r250Markers) {
                if (-not $assignments[0].Extent.Text.Contains("'" + $marker + "'")) {
                    throw ('R252_R250_MARKER_MISSING ' + $marker)
                }
            }
            $loops = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.ForEachStatementAst]) -and
                ($_.Extent.Text.Contains('foreach ($marker in $r250ExpectedMarkers)')) -and
                ($_.Extent.Text.Contains('$bridgeResults')) -and
                ($_.Extent.Text.Contains('R250_REQUIRED_MARKER_MISSING'))
            })
            if ($loops.Count -ne 1) {
                throw 'R252_R250_ASSERTION_NOT_TOPLEVEL'
            }
            $loopBody = @($loops[0].Body.Statements)
            if ($loopBody.Count -ne 1 -or
                $loopBody[0] -isnot [System.Management.Automation.Language.IfStatementAst]) {
                throw 'R252_R250_IF_CHECK_NOT_DIRECT'
            }
            $ifAst = $loopBody[0]
            if ($ifAst.Clauses.Count -ne 1 -or $null -ne $ifAst.ElseClause) {
                throw 'R252_R250_IF_BRANCH_CHANGED'
            }
            $condition = $ifAst.Clauses[0].Item1.Extent.Text
            if (-not ($condition.Contains('$bridgeResults') -and
                      $condition.Contains('-notlike') -and
                      $condition.Contains('$marker'))) {
                throw 'R252_R250_CONDITION_CHANGED'
            }
            $ifBody = @($ifAst.Clauses[0].Item2.Statements)
            if ($ifBody.Count -ne 1 -or
                $ifBody[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $ifBody[0].Extent.Text.Contains('R250_REQUIRED_MARKER_MISSING')) {
                throw 'R252_R250_THROW_MISSING'
            }

            # R259: two new native execution witnesses must be produced by
            # the direct R234 bridge command and asserted in its own script.
            $r259Required = @(
                'R259_APISET_NATIVE_TWO_IMPORT_PASS'
                'R259_APISET_NEGATIVE_PASS mutants=7 oversized=1'
                'R259_APISET_LIFETIMES_PASS serial=256 parallel=256'
            )
            $r259Sets = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.AssignmentStatementAst]) -and
                ($_.Left.Extent.Text -ceq '$r259ExpectedMarkers')
            })
            if ($r259Sets.Count -ne 1) { throw 'R259_MARKER_ASSIGNMENT_NOT_TOPLEVEL' }
            foreach ($marker in $r259Required) {
                if (-not $r259Sets[0].Extent.Text.Contains("'" + $marker + "'")) {
                    throw ('R259_REQUIRED_MARKER_NOT_IN_SET ' + $marker)
                }
            }
            $r259Loops = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_ -is [System.Management.Automation.Language.ForEachStatementAst]) -and
                ($_.Extent.Text.Contains('foreach ($marker in $r259ExpectedMarkers)'))
            })
            if ($r259Loops.Count -ne 1 -or
                $r259Loops[0].Body.Statements.Count -ne 1 -or
                $r259Loops[0].Body.Statements[0] -isnot [System.Management.Automation.Language.IfStatementAst]) {
                throw 'R259_REQUIRED_LOOP_NOT_TOPLEVEL'
            }
            $r259If = $r259Loops[0].Body.Statements[0]
            if ($r259If.Clauses.Count -ne 1 -or $null -ne $r259If.ElseClause -or
                -not ($r259If.Clauses[0].Item1.Extent.Text.Contains('$bridgeResults') -and
                      $r259If.Clauses[0].Item1.Extent.Text.Contains('$marker') -and
                      $r259If.Clauses[0].Item1.Extent.Text.Contains('-notlike')) -or
                $r259If.Clauses[0].Item2.Statements.Count -ne 1 -or
                $r259If.Clauses[0].Item2.Statements[0] -isnot [System.Management.Automation.Language.ThrowStatementAst] -or
                -not $r259If.Clauses[0].Item2.Statements[0].Extent.Text.Contains('R259_REQUIRED_MARKER_MISSING')) {
                throw 'R259_MARKER_GATE_NOT_FAIL_CLOSED'
            }
            $r259Success = @($scriptAst.EndBlock.Statements | Where-Object {
                ($_.Extent.Text.Trim() -ceq "Write-Output 'R259_APISET_NATIVE_CI_PASS cases=3'")
            })
            if ($r259Success.Count -ne 1) { throw 'R259_SUCCESS_WITNESS_NOT_TOPLEVEL' }
        }
    }
    # R244 must be checked in the same enabled R240 native compile/run step.
    $fenceStep = [regex]::Match($nativeJob.Value, '(?ms)^      - name: R240 native D3D12 copy fence selftest\n.*?(?=^      - name:|\z)')
    $fenceMarker = '              ''R244_FAIL_CLOSED_DIFFERENTIAL_PASS negatives=4 positive=1'','
    if (-not $fenceStep.Success -or -not @($fenceStep.Value.Split([char]10) | Where-Object { $_ -ceq $fenceMarker }).Count) {
        throw 'R244_FAIL_CLOSED_MARKER_NOT_BOUND_TO_NATIVE_GATE'
    }
    $r250Step = [regex]::Match($nativeJob.Value, '(?ms)^      - name: R250 native Win64 virtual unwind and SDK layout oracle\n.*?(?=^      - name:|\z)')
    if (-not $r250Step.Success -or
        $r250Step.Value -cnotmatch "(?m)^          Write-Output 'R250_NATIVE_UNWIND_CI_PASS'$") {
        throw 'R250_NATIVE_WITNESS_NOT_BOUND_TO_STEP'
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
        'on:'
        '  push:'
        '    branches: [main]'
        '  pull_request:'
        '    branches: [main]'
        '  workflow_dispatch:'
        '  windows-native:'
        '    needs: publication-policy'
        '    runs-on: windows-2022'
        '      - name: Exact native source identity'
        '      - name: Rust format'
        '        run: cargo fmt --all -- --check'
        '      - name: Strict Rust Clippy'
        '        run: cargo clippy --workspace --all-targets --locked -- -D warnings'
        '      - name: Native Rust regression tests'
        '        run: cargo test --workspace --locked -- --test-threads=1'
        '      - name: Cross-format Git blob SHA-1 and SHA-256'
        '      - name: Native executable build'
        '        run: cargo build --workspace --locked'
        '      - name: R285 source-bound native metadata CLI admission'
        '        shell: pwsh'
        '        run: |'
        '          $coverage = @(& $exe coverage $exe)'
        '          $triage = @(& $exe triage $exe)'
        '          Write-Output ''R285_NATIVE_CLI_SOURCE_BOUNDARY_PASS positives=2 negatives=1'''
        '      - name: R288 fail-closed owner admission mutation negative'
        '        shell: pwsh'
        '        run: |'
        '          pwsh -NoProfile -NonInteractive -File ./tests/r288-owner-title-admission.ps1'
        '          if ($LASTEXITCODE -ne 0) { throw ''R288_OWNER_ADMISSION_MUTATION_FAILED'' }'
        '          Write-Output ''R288_OWNER_ADMISSION_MUTATION_CI_PASS'''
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
        '          $r250ExpectedMarkers = @('
        '              ''R250_TWO_IMPORT_WIN64_ABI_PASS cases=6'','
        '              ''R250_TWO_IMPORT_MUTANTS_REJECTED cases=15'','
        '              ''R250_CLI_TWO_IMPORT_PASS positives=6 negatives=5'','
        '              ''R250_WIN32_HOST_IAT_NATIVE_PASS'','
        '              ''R250_HOST_IMPORT_MUTANTS_REJECTED cases=8'','
        '              ''R250_WIN32_HOST_IAT_CLI_PASS positives=1 negatives=2'','
        '              ''R250_NAMED_PID_HOST_ABI_PASS cases=6 negatives=8'','
        '              ''R250_CLI_PID_HOST_IAT_PASS positives=4 negatives=4'''
        '          )'
        '          foreach ($marker in $r250ExpectedMarkers) {'
        '            if (($bridgeResults -join "`n") -notlike (''*'' + $marker + ''*'')) {'
        '              throw (''R250_REQUIRED_MARKER_MISSING '' + $marker)'
        '            }'
        '          }'
        '          $r259ExpectedMarkers = @('
        '              ''R259_APISET_NATIVE_TWO_IMPORT_PASS'','
        '              ''R259_APISET_NEGATIVE_PASS mutants=7 oversized=1'','
        '              ''R259_APISET_LIFETIMES_PASS serial=256 parallel=256'''
        '          )'
        '          foreach ($marker in $r259ExpectedMarkers) {'
        '            if (($bridgeResults -join [Environment]::NewLine) -notlike (''*'' + $marker + ''*'')) {'
        '              throw (''R259_REQUIRED_MARKER_MISSING '' + $marker)'
        '            }'
        '          }'
        '          Write-Output ''R259_APISET_NATIVE_CI_PASS cases=3'''
        '      - name: R235 bounded host work budget differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $budgetResults = @(& cargo.exe test --locked --offline --test work_budget -- --nocapture --test-threads=1)'
        '      - name: R236 native DXGI budget ABI selftest'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $observedDxgi = @(& pwsh -NoProfile -NonInteractive -File ./tests/r236-dxgi-budget.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '      - name: R237 changing DXGI budget admission differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $dynamicResults = @(& cargo.exe test --locked --offline --test dxgi_admission -- --nocapture --test-threads=1)'
        '      - name: R240 native D3D12 copy fence selftest'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $d3d12Results = @(& pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '          $r244ExpectedMarkers = @('
        '              ''R244_FAIL_CLOSED_DIFFERENTIAL_PASS negatives=4 positive=1'','
        '              ''R240_NATIVE_D3D12_CI_SELFTEST_PASS'''
        '          )'
        '      - name: R271 DXIL source-keyed precompile cache differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $cacheResults = @(& pwsh -NoProfile -NonInteractive -File ./tests/r271-precompile-cache.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '          if ($LASTEXITCODE -ne 0 -or $cacheResults -cnotcontains ''R271_DXIL_PRECOMPILE_HIT_MISS_PASS cases=2'' -or $cacheResults -cnotcontains ''R271_DXIL_PRECOMPILE_NO_REWRITE_PASS'' -or $cacheResults -cnotcontains ''R271_DXIL_PRECOMPILE_INVALIDATION_PASS cases=3'' -or $cacheResults -cnotcontains ''R271_DXIL_PRECOMPILE_NEGATIVES_PASS cases=4'' -or $cacheResults -cnotcontains ''R272_SOURCE_PREPROCESSOR_NEGATIVES_PASS cases=2'' -or $cacheResults -cnotcontains ''R279_DXIL_FORGED_DIGEST_MAGIC_NEGATIVE_PASS cases=1'' -or $cacheResults -cnotcontains ''R280_DXBC_CONTAINER_SIZE_NEGATIVE_PASS cases=1'' -or $cacheResults -cnotcontains ''R284_DXBC_PART_BOUNDS_NEGATIVES_PASS cases=2'' -or $cacheResults -cnotcontains ''R285_DXBC_PART_SPAN_NEGATIVES_PASS cases=2'' -or $cacheResults -cnotcontains ''R271_OWNED_TEST_SCRATCH_CLEANED'') {'
        '            throw ''R271_PRECOMPILE_NATIVE_CI_FAILED'''
        '          }'
        '          $cacheResults | ForEach-Object { Write-Output $_ }'
        '          Write-Output ''R271_PRECOMPILE_NATIVE_CI_PASS'''
        '      - name: R259 native DXIL compute selftest'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $computeResults = @(& pwsh -NoProfile -NonInteractive -File ./tests/r259-dxil-compute.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '      - name: R250 native Win64 virtual unwind and SDK layout oracle'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $layout = @(& pwsh -NoProfile -NonInteractive -File ./tests/r250-win64-context-layout.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '          $native = @(& cargo.exe test --locked --offline --test import_bridge r250_cli_reconstructs_native_prolog_body_and_epilog -- --nocapture --test-threads=1)'
        '          Write-Output ''R250_NATIVE_UNWIND_CI_PASS'''
        '      - name: R253 first-hop redacted import coverage differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $firstHop = @(& cargo.exe test --locked --offline --test import_symbols r253_first_hop_coverage_is_redacted_and_never_admits_guest_execution -- --exact --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($firstHop -join "`n") -notlike ''*R253_FIRST_HOP_REDACTED_CANDIDATE_PASS positives=1 negatives=2*'')) {'
        '            throw ''R253_NATIVE_FIRST_HOP_ORACLE_FAILED'''
        '          }'
        '          Write-Output ''R253_FIRST_HOP_NATIVE_CI_PASS'''
        '      - name: R255 first-uncovered import-coordinate differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $uncovered = @(& cargo.exe test --locked --offline --test import_symbols r255_first_non_candidate_location_is_redacted_and_never_admits_guest_code -- --exact --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($uncovered -join "`n") -notlike ''*R255_FIRST_NON_CANDIDATE_DIFFERENTIAL_PASS cases=5*'')) {'
        '            throw ''R255_NATIVE_FIRST_DIFFERENCE_FAILED'''
        '          }'
        '          Write-Output ''R255_FIRST_UNCOVERED_NATIVE_CI_PASS'''
        '      - name: R255 source-bound import contract audit differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $audit = @(& cargo.exe test --locked --offline --test import_contracts -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0) { throw ''R255_IMPORT_CONTRACT_NATIVE_TEST_FAILED'' }'
        '          $r255ExpectedMarkers = @('
        '              ''R253_CONTRACT_FIRST_GAP_CLI_PASS'','
        '              ''R253_LATE_INVALID_ORDINAL_NO_PARTIAL_RECEIPT_PASS'','
        '              ''R253_DLL_CASE_AND_SYMBOL_CASE_DIFFERENTIAL_PASS'','
        '              ''R253_MALFORMED_IAT_NO_PARTIAL_RECEIPT_PASS'','
        '              ''R253_SHARED_PARSER_DIFFERENTIAL_PASS positives=2 negatives=2'','
        '              ''R256_APISET_BOOST_FIRST_IMPORT_PASS'','
        '              ''R256_APISET_CASE_VERSION_DIFFERENTIAL_PASS'','
        '              ''R256_ALL_KNOWN_APISET_STILL_NO_BOOT_PASS'','
        '              ''R256_APISET_ORDINAL_NO_INFERRED_NAME_PASS'','
        '              ''R256_APISET_LATE_INVALID_NO_PARTIAL_REPORT_PASS'','
        '              ''R257_APISET_PID_TID_SHARED_FIRST_HOP_PASS'','
        '              ''R257_APISET_PID_TID_NEGATIVES_PASS'''
        '          )'
        '          foreach ($marker in $r255ExpectedMarkers) {'
        '            if (($audit -join "`n") -notlike (''*'' + $marker + ''*'')) {'
        '              throw (''R255_IMPORT_CONTRACT_WITNESS_MISSING '' + $marker)'
        '            }'
        '          }'
        '          Write-Output ''R255_IMPORT_CONTRACT_CI_PASS cases=5'''
        '          Write-Output ''R256_APISET_TYPED_CONTRACT_CI_PASS cases=5'''
        '          Write-Output ''R257_APISET_PID_TID_CI_PASS cases=2'''
        '      - name: R257 read-only external runtime observer selftest'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $probe = @(& pwsh -NoProfile -NonInteractive -File ./tests/r257-victory-live.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '          if ($LASTEXITCODE -ne 0 -or (($probe -join "`n") -notlike ''*R257_NATIVE_OBSERVER_CONTRACT_PASS cases=5*'')) {'
        '            throw ''R257_OBSERVER_CI_SELFTEST_FAILED'''
        '          }'
        '      - name: R264 public API-set loader first-gap differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $apiSetProbe = @(& cargo.exe test --locked --offline --test import_contracts r264_ -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($apiSetProbe -join [Environment]::NewLine) -notlike ''*R264_SINGLE_SCAN_FIRST_GAP_PASS*'') -or (($apiSetProbe -join [Environment]::NewLine) -notlike ''*R264_APISET_LOADER_NAME_ONLY_PASS*'') -or (($apiSetProbe -join [Environment]::NewLine) -notlike ''*R264_V110_PUBLIC_APISET_LOADER_PASS*'') -or (($apiSetProbe -join [Environment]::NewLine) -notlike ''*R264_APISET_CASE_MODULE_ORDINAL_NEGATIVES_PASS cases=4*'') -or (($apiSetProbe -join [Environment]::NewLine) -notlike ''*R264_CORRUPT_IAT_NO_PARTIAL_OBSERVATION_PASS*'')) {'
        '            throw ''R264_APISET_NATIVE_CI_FAILED'''
        '          }'
        '          Write-Output ''R264_APISET_NATIVE_CI_PASS'''
        '      - name: R263 bounded first-gap host export name differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $hostProbe = @(& cargo.exe test --locked --offline --test import_contracts r26 -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($hostProbe -join [Environment]::NewLine) -notlike ''*R263_PUBLIC_HOST_NAME_ONLY_PASS*'') -or (($hostProbe -join [Environment]::NewLine) -notlike ''*R263_WRONG_CASE_MODULE_ORDINAL_REJECTED cases=3*'') -or (($hostProbe -join [Environment]::NewLine) -notlike ''*R263_LATE_CORRUPT_IAT_NO_RECEIPT_PASS*'') -or (($hostProbe -join [Environment]::NewLine) -notlike ''*R264_SINGLE_VALIDATED_IMPORT_PASS*'') -or (($hostProbe -join [Environment]::NewLine) -notlike ''*R264_LATE_INVALID_IAT_NO_ADVISORY_PASS*'')) {'
        '            throw ''R263_HOST_NAME_CI_FAILED'''
        '          }'
        '          Write-Output ''R263_FIRST_GAP_HOST_NAME_CI_PASS'''
        '      - name: R261 bounded live DXGI telemetry differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $live = @(& cargo.exe test --locked --offline --test r256_gpu_fence_trace r261_ -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($live -join "`n") -notlike ''*R261_LIVE_DXGI_FIELDS_REJECTED cases=4*'') -or (($live -join "`n") -notlike ''*R261_LIVE_OVERBUDGET_ALLOWED cases=1*'')) {'
        '            throw ''R261_GPU_LIVE_CI_FAILED'''
        '          }'
        '          Write-Output ''R261_GPU_LIVE_NATIVE_CI_PASS'''
        '      - name: R262 sparse PE image header-only native differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $sparse = @(& cargo.exe test --locked --offline --test sparse_layout -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($sparse -join [Environment]::NewLine) -notlike ''*R262_LARGE_LAYOUT_CLI_PASS*'') -or (($sparse -join [Environment]::NewLine) -notlike ''*R262_SPARSE_NEGATIVES_PASS cases=7*'') -or (($sparse -join [Environment]::NewLine) -notlike ''*R262_HEADER_ONLY_PLAN_PASS file_virtual=1073741824 header_read_limit=2048*'') -or (($sparse -join [Environment]::NewLine) -notlike ''*R262_REORDERED_NONOVERLAP_PASS*'')) {'
        '            throw ''R262_SPARSE_NATIVE_CI_FAILED'''
        '          }'
        '          Write-Output ''R262_SPARSE_NATIVE_CI_PASS cases=4'''
        '      - name: R264 Windows sparse virtual memory ownership differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $vm = @(& cargo.exe test --locked --offline --test sparse_vm -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($vm -join [Environment]::NewLine) -notlike ''*R264_VIRTUAL_RESERVE_SELECTIVE_COMMIT_PASS reserved=201326592 committed=8192*'') -or (($vm -join [Environment]::NewLine) -notlike ''*R264_PRECOMMIT_FAIL_CLOSED_PASS negatives=7*'') -or (($vm -join [Environment]::NewLine) -notlike ''*R264_MALFORMED_RESERVATION_REJECTED cases=5*'') -or (($vm -join [Environment]::NewLine) -notlike ''*R264_RELEASE_CYCLES_PASS cycles=32 guest_executed=0*'')) {'
        '            throw ''R264_SPARSE_VM_NATIVE_CI_FAILED'''
        '          }'
        '          Write-Output ''R264_SPARSE_VM_NATIVE_CI_PASS cases=4'''
        '      - name: R266 sparse PE raw-byte Win32 read-only differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $rawPages = @(& cargo.exe test --locked --offline --test sparse_raw_pages -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($rawPages -join [Environment]::NewLine) -notlike ''*R266_RAW_PAGE_ORACLE_PASS reserved=201326592 committed=12288 pages=3 guest_executed=0*'') -or (($rawPages -join [Environment]::NewLine) -notlike ''*R266_FILE_METADATA_NEGATIVES_PASS cases=5*'') -or (($rawPages -join [Environment]::NewLine) -notlike ''*R266_PAGE_PRECOMMIT_NEGATIVES_PASS cases=7*'') -or (($rawPages -join [Environment]::NewLine) -notlike ''*R266_PAGE_COPY_RELEASE_PASS cycles=64 guest_executed=0*'')) {'
        '            throw ''R266_NATIVE_RAW_PAGE_CI_FAILED'''
        '          }'
        '          Write-Output ''R266_NATIVE_RAW_PAGE_CI_PASS cases=4'''
        '      - name: R268 exact PE Win64 six-argument indirect IAT differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $sixArgs = @(& cargo.exe test --locked --offline --test six_arg_import -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or ($sixArgs -cnotcontains ''test r268_six_win64_arguments_survive_indirect_iat_call ... R268_SIX_ARG_IAT_NATIVE_PASS cases=10'') -or ($sixArgs -cnotcontains ''test r268_nonallowlisted_machine_and_import_mutations_are_rejected ... R268_SIX_ARG_MUTANTS_REJECTED cases=12'') -or ($sixArgs -cnotcontains ''test r268_repeat_native_wx_iat_and_unwind_lifetimes ... R268_SIX_ARG_LIFETIME_PASS iterations=32'')) {'
        '            throw ''R268_SIX_ARG_NATIVE_CI_FAILED'''
        '          }'
        '          $sixArgs | ForEach-Object { Write-Output $_ }'
        '          Write-Output ''R268_SIX_ARG_CI_PASS cases=3'''
        '      - name: R269 fixed PE owned Win64 thread IAT differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $ownedThread = @(& cargo.exe test --locked --offline --test owned_thread_import -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($ownedThread -join [Environment]::NewLine) -notlike ''*R269_GUEST_IAT_OWNED_THREAD_PASS cases=4*'') -or (($ownedThread -join [Environment]::NewLine) -notlike ''*R269_GUEST_IAT_NEGATIVES_PASS cases=15*'') -or (($ownedThread -join [Environment]::NewLine) -notlike ''*R269_GUEST_IAT_THREAD_LIFETIME_PASS iterations=32*'')) {'
        '            throw ''R269_OWNED_THREAD_IAT_CI_FAILED'''
        '          }'
        '          $ownedThread | ForEach-Object { Write-Output $_ }'
        '          Write-Output ''R269_OWNED_THREAD_IAT_NATIVE_CI_PASS cases=3'''
        '      - name: R269 native GPU failure witness differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $fault = @(& cargo.exe test --locked --offline --test r256_gpu_fence_trace r269_native_gpu_failure_cannot_hide_behind_complete_success_receipt -- --exact --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or (($fault -join [Environment]::NewLine) -notlike ''*R269_GPU_FAULT_WITNESS_NEGATIVES_PASS cases=10*'')) {'
        '            throw ''R269_NATIVE_GPU_FAULT_CI_FAILED'''
        '          }'
        '          $fault | ForEach-Object { Write-Output $_ }'
        '          Write-Output ''R269_NATIVE_GPU_FAULT_CI_PASS'''
        '      - name: R258 bounded WER fail-fast signature differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $wer = @(& pwsh -NoProfile -NonInteractive -File ./tests/r258-wer-crash.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        '          if ($LASTEXITCODE -ne 0 -or (($wer -join "`n") -notlike ''*R258_NATIVE_WER_CONTRACT_PASS cases=9*'')) {'
        '            throw ''R258_WER_CI_DIFFERENTIAL_FAILED'''
        '          }'
        '      - name: R260 bounded x64 minidump and CLI differential'
        '        shell: pwsh'
        '        run: |'
        '          $ErrorActionPreference = ''Stop'''
        '          $dump = @(& cargo.exe test --locked --offline --test minidump_fault -- --nocapture --test-threads=1)'
        '          if ($LASTEXITCODE -ne 0 -or'
        '              (($dump -join "`n") -notlike ''*R260_MINIDUMP_SYNTHETIC_PASS cases=9 negatives=8*'') -or'
        '              (($dump -join "`n") -notlike ''*R260_MINIDUMP_CLI_ROUNDTRIP_PASS*'') -or'
        '              (($dump -join "`n") -notlike ''*R260_MINIDUMP_CLI_BAD_MAGIC_REJECTED_PASS*'')) {'
        '            throw ''R260_MINIDUMP_CI_DIFFERENTIAL_FAILED'''
        '          }'
    ) -join [Environment]::NewLine
    Assert-NativeCi $nativeFixture
    # R271: an omitted manual trigger must fail before native gate acceptance.
    $withoutDispatch = $nativeFixture.Replace('  workflow_dispatch:', '')
    $caught = $false
    try { Assert-NativeCi $withoutDispatch } catch {
        $caught = $_.Exception.Message -ceq 'R271_EXACT_MAIN_DISPATCH_REQUIRED'
    }
    if (-not $caught) { throw 'R271_MANUAL_DISPATCH_FAIL_OPEN' }
    Write-Output 'R271_MANUAL_DISPATCH_NEGATIVE_PASS cases=1'
    # R275: manual workflow success is not a PR merge-context status.
    # Both default-branch push and pull_request triggers are mandatory.
    $separator = [Environment]::NewLine
    $requiredEvents = @(
        ('  push:' + $separator + '    branches: [main]')
        ('  pull_request:' + $separator + '    branches: [main]')
    )
    foreach ($event in $requiredEvents) {
        if (-not $nativeFixture.Contains($event)) { throw 'R275_CI_EVENT_FIXTURE_DRIFT' }
        foreach ($mutation in @('', $event.Replace('[main]', '[dev]'))) {
            $mutant = $nativeFixture.Replace($event, $mutation)
            if ($mutant -ceq $nativeFixture) { throw 'R275_EVENT_MUTANT_NOT_APPLIED' }
            $caught = $false
            try { Assert-NativeCi $mutant } catch {
                $caught = $_.Exception.Message -ceq 'R275_DEFAULT_BRANCH_EVENT_REQUIRED'
            }
            if (-not $caught) { throw 'R275_EVENT_TRIGGER_FAIL_OPEN' }
        }
    }
    Write-Output 'R275_DEFAULT_BRANCH_EVENT_NEGATIVES_PASS cases=4'
    # R277: duplicated or missing root event map must never get a PASS.
    foreach ($mutant in @(
        $nativeFixture.Replace('on:', ''),
        ($nativeFixture + [Environment]::NewLine + 'on:' + [Environment]::NewLine + '  workflow_dispatch:')
    )) {
        if ($mutant -ceq $nativeFixture) { throw 'R277_ROOT_EVENT_MUTANT_NOT_APPLIED' }
        $caught = $false
        try { Assert-NativeCi $mutant } catch {
            $caught = $_.Exception.Message -ceq 'R277_ON_BLOCK_REQUIRED'
        }
        if (-not $caught) { throw 'R277_EVENT_ROOT_FAIL_OPEN' }
    }
    Write-Output 'R277_EVENT_ROOT_NEGATIVES_PASS cases=2'
    # R252 test-first: losing a mandatory R250 marker or its assertion must fail.
    $r252Mutations = @(
        '              ''R250_TWO_IMPORT_WIN64_ABI_PASS cases=6'','
        '              ''R250_CLI_PID_HOST_IAT_PASS positives=4 negatives=4'''
        '              throw (''R250_REQUIRED_MARKER_MISSING '' + $marker)'
    )
    foreach ($removed in $r252Mutations) {
        $mutant = $nativeFixture.Replace($removed, '')
        if ($removed -like '*R250_CLI_PID_HOST_IAT_PASS*') {
            # Removing the final array element must also remove the previous comma.
            $mutant = $mutant.Replace(
                "              'R250_NAMED_PID_HOST_ABI_PASS cases=6 negatives=8',",
                "              'R250_NAMED_PID_HOST_ABI_PASS cases=6 negatives=8'")
        }
        if ($mutant -ceq $nativeFixture) { throw 'R252_MUTANT_NOT_APPLIED' }
        $caught = $false
        try { Assert-NativeCi $mutant } catch {
            $caught = $_.Exception.Message -like 'R252_*'
        }
        if (-not $caught) { throw ('R252_R250_MARKER_FAIL_OPEN ' + $removed) }
    }
    $r252NoThrow = $nativeFixture.Replace(
        '              throw (''R250_REQUIRED_MARKER_MISSING '' + $marker)',
        '              Write-Output (''R250_REQUIRED_MARKER_MISSING '' + $marker)')
    $caught = $false
    try { Assert-NativeCi $r252NoThrow } catch {
        $caught = $_.Exception.Message -like 'R252_*'
    }
    if (-not $caught) { throw 'R252_NO_THROW_MARKER_CHECK_ACCEPTED' }
    Write-Output 'R252_R250_MARKER_NEGATIVES_PASS cases=4'
    foreach ($drop in @('    needs: publication-policy', '      - name: Native Rust regression tests', '      - name: Cross-format Git blob SHA-1 and SHA-256', '      - name: R228 bounded native import scan', '      - name: Native executable positive and negative', '      - name: R222 native Windows import TLS differential', '          $observed = @(& $script -RepoRoot $env:GITHUB_WORKSPACE)', '      - name: R230 native x64 machine code differential', '          $entryResults = @(& cargo.exe test --locked --offline --test native_entry -- --nocapture --test-threads=1)', '      - name: R233 fixed synthetic PE entry differential', '          $mappedResults = @(& cargo.exe test --locked --offline --test mapped_entry -- --nocapture --test-threads=1)', '      - name: R234 fixed Win64 synthetic IAT callback differential', '          $bridgeResults = @(& cargo.exe test --locked --offline --test import_bridge -- --nocapture --test-threads=1)', '      - name: R235 bounded host work budget differential', '          $budgetResults = @(& cargo.exe test --locked --offline --test work_budget -- --nocapture --test-threads=1)')) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $_.Exception.Message -like 'R211_NATIVE_CI_INCOMPLETE *' }
        if (-not $caught) { throw ('R216_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    # R287: a source-matched native CLI is not optional. Deleting each
    # required line from the actual workflow must fail closed.
    $r287Required = @(
        '      - name: R285 source-bound native metadata CLI admission'
        '          $coverage = @(& $exe coverage $exe)'
        '          $triage = @(& $exe triage $exe)'
        "          Write-Output 'R285_NATIVE_CLI_SOURCE_BOUNDARY_PASS positives=2 negatives=1'"
    )
    foreach ($requiredLine in $r287Required) {
        if (-not $nativeFixture.Contains($requiredLine)) { throw 'R287_CLI_FIXTURE_MISSING' }
        $mutant = $nativeFixture.Replace($requiredLine, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R287_NATIVE_CLI_GATE_FAIL_OPEN ' + $requiredLine) }
    }
    Write-Output 'R287_NATIVE_CLI_GATE_NEGATIVES_PASS cases=4'
    # R288: deleting the Windows mutation-test invocation or its fail gate
    # must not produce a green publication policy.
    $r288Required = @(
        '      - name: R288 fail-closed owner admission mutation negative'
        '          pwsh -NoProfile -NonInteractive -File ./tests/r288-owner-title-admission.ps1'
        '          if ($LASTEXITCODE -ne 0) { throw ''R288_OWNER_ADMISSION_MUTATION_FAILED'' }'
        "          Write-Output 'R288_OWNER_ADMISSION_MUTATION_CI_PASS'"
    )
    foreach ($requiredLine in $r288Required) {
        if (-not $nativeFixture.Contains($requiredLine)) { throw 'R288_CI_FIXTURE_MISSING' }
        $mutant = $nativeFixture.Replace($requiredLine, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $_.Exception.Message -like 'R211_NATIVE_CI_INCOMPLETE *' }
        if (-not $caught) { throw ('R288_CI_FAIL_OPEN ' + $requiredLine) }
    }
    Write-Output 'R288_OWNER_ADMISSION_CI_MUTANTS_PASS cases=4'
    # R235 - mutate the original full synthetic native job; expect rejection.
    $cargoCommands = @(
        '        run: cargo fmt --all -- --check'
        '        run: cargo clippy --workspace --all-targets --locked -- -D warnings'
        '        run: cargo test --workspace --locked -- --test-threads=1'
        '        run: cargo build --workspace --locked'
    )
    foreach ($command in $cargoCommands) {
        if (-not $nativeFixture.Contains($command)) { throw ('R235_NOOP_FIXTURE_MISSING ' + $command) }
        $mutant = $nativeFixture.Replace($command, "        run: Write-Output 'R235_NOOP'")
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R235_CARGO_NOOP_ACCEPTED ' + $command) }
    }
    Write-Output 'R235_CARGO_NOOP_MUTANTS_REJECTED cases=4'
    # R289: default-members must not silently exclude new workspace crates.
    foreach ($scoped in @(
        '        run: cargo clippy --workspace --all-targets --locked -- -D warnings'
        '        run: cargo test --workspace --locked -- --test-threads=1'
        '        run: cargo build --workspace --locked'
    )) {
        if (-not $nativeFixture.Contains($scoped)) { throw ('R289_SCOPE_FIXTURE_MISSING ' + $scoped) }
        $mutant = $nativeFixture.Replace($scoped, $scoped.Replace(' --workspace', ''))
        if ($mutant -ceq $nativeFixture) { throw 'R289_SCOPE_MUTATION_NOT_APPLIED' }
        $caught = $false
        try { Assert-NativeCi $mutant } catch {
            $caught = $_.Exception.Message -like 'R235_NATIVE_CARGO_COMMAND_MISMATCH*'
        }
        if (-not $caught) { throw 'R289_UNSCOPED_CARGO_ADMITTED' }
    }
    Write-Output 'R289_WORKSPACE_SCOPE_NEGATIVES_PASS cases=3'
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
    # R236 refuses a missing native DXGI step, missing exact invocation
    # and a command displaced into an unrelated CI step.
    $r236Command = '          $observedDxgi = @(& pwsh -NoProfile -NonInteractive -File ./tests/r236-dxgi-budget.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
    foreach ($drop in @('      - name: R236 native DXGI budget ABI selftest', $r236Command)) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R236_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    $misplaced = $nativeFixture.Replace($r236Command, '')
    $misplaced = $misplaced.Replace('      - name: Rust format', ($r236Command + "`n      - name: Rust format"))
    $caught = $false
    try { Assert-NativeCi $misplaced } catch { $caught = $true }
    if (-not $caught) { throw 'R236_MISPLACED_COMMAND_ACCEPTED' }
    Write-Output 'R236_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=3'
    # Fail closed on the R237 step or its command disappearing, being moved,
    # or being replaced by an advisory disabled command.
    $r237Command = '          $dynamicResults = @(& cargo.exe test --locked --offline --test dxgi_admission -- --nocapture --test-threads=1)'
    foreach ($drop in @('      - name: R237 changing DXGI budget admission differential', $r237Command)) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R237_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    $moved = $nativeFixture.Replace($r237Command, '')
    $moved = $moved.Replace('      - name: Rust format', ($r237Command + "`n      - name: Rust format"))
    $caught = $false
    try { Assert-NativeCi $moved } catch { $caught = $true }
    if (-not $caught) { throw 'R237_MISPLACED_NATIVE_GATE_ACCEPTED' }
    $disabled = $nativeFixture.Replace('      - name: R237 changing DXGI budget admission differential', "      - name: R237 changing DXGI budget admission differential`n        if: false")
    $caught = $false
    try { Assert-NativeCi $disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R237_SKIPPED_NATIVE_GATE_ACCEPTED' }
    Write-Output 'R237_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=4'
    # R240: original compiler + mutation controls must stay in a named,
    # enabled Windows native CI step with the exact executable invocation.
    $r240Step = '      - name: R240 native D3D12 copy fence selftest'
    $r240Cmd = '          $d3d12Results = @(& pwsh -NoProfile -NonInteractive -File ./tests/r240-d3d12-lifetime.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
    foreach ($drop in @($r240Step, $r240Cmd)) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R240_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    $moved = $nativeFixture.Replace($r240Cmd, '')
    $moved = $moved.Replace('      - name: Rust format', ($r240Cmd + [Environment]::NewLine + '      - name: Rust format'))
    $caught = $false
    try { Assert-NativeCi $moved } catch { $caught = $true }
    if (-not $caught) { throw 'R240_MISPLACED_NATIVE_GATE_ACCEPTED' }
    $skipped = $nativeFixture.Replace($r240Step, ($r240Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R240_SKIPPED_NATIVE_GATE_ACCEPTED' }
    Write-Output 'R240_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=4'
    $r259Step = '      - name: R259 native DXIL compute selftest'
    $r259Cmd = '          $computeResults = @(& pwsh -NoProfile -NonInteractive -File ./tests/r259-dxil-compute.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
    foreach ($drop in @($r259Step, $r259Cmd)) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R259_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    $disabled = $nativeFixture.Replace($r259Step, ($r259Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R259_SKIPPED_NATIVE_GATE_ACCEPTED' }
    Write-Output 'R259_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=3'
    # R271: each missing native witness, command, throw or disabled
    # workflow step must reject publication, not merely suppress a PASS.
    $r271Step = '      - name: R271 DXIL source-keyed precompile cache differential'
    $r271Missing = @(
        $r271Step
        '          $cacheResults = @(& pwsh -NoProfile -NonInteractive -File ./tests/r271-precompile-cache.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
        'R271_DXIL_PRECOMPILE_HIT_MISS_PASS cases=2'
        'R271_DXIL_PRECOMPILE_NO_REWRITE_PASS'
        'R271_DXIL_PRECOMPILE_INVALIDATION_PASS cases=3'
        'R271_DXIL_PRECOMPILE_NEGATIVES_PASS cases=4'
        'R272_SOURCE_PREPROCESSOR_NEGATIVES_PASS cases=2'
        'R279_DXIL_FORGED_DIGEST_MAGIC_NEGATIVE_PASS cases=1'
        'R280_DXBC_CONTAINER_SIZE_NEGATIVE_PASS cases=1'
        'R284_DXBC_PART_BOUNDS_NEGATIVES_PASS cases=2'
        'R285_DXBC_PART_SPAN_NEGATIVES_PASS cases=2'
        'R271_OWNED_TEST_SCRATCH_CLEANED'
        '            throw ''R271_PRECOMPILE_NATIVE_CI_FAILED'''
        '          Write-Output ''R271_PRECOMPILE_NATIVE_CI_PASS'''
    )
    foreach ($missing in $r271Missing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R271_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R271_NATIVE_CI_FAIL_OPEN ' + $missing) }
    }
    $disabled271 = $nativeFixture.Replace($r271Step, ($r271Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabled271 } catch { $caught = $true }
    if (-not $caught) { throw 'R271_NATIVE_CI_DISABLED_ACCEPTED' }
    Write-Output 'R271_NATIVE_CI_NEGATIVES_PASS cases=14'
    # R250 RED: removing, relocating or disabling the SDK/Rust oracle
    # must make publication policy reject the workflow.
    $r250Step = '      - name: R250 native Win64 virtual unwind and SDK layout oracle'
    $r250Layout = '          $layout = @(& pwsh -NoProfile -NonInteractive -File ./tests/r250-win64-context-layout.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
    $r250Rust = '          $native = @(& cargo.exe test --locked --offline --test import_bridge r250_cli_reconstructs_native_prolog_body_and_epilog -- --nocapture --test-threads=1)'
    foreach ($drop in @($r250Step, $r250Layout, $r250Rust)) {
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R250_MISSING_NATIVE_GATE_ACCEPTED ' + $drop) }
    }
    $moved = $nativeFixture.Replace($r250Layout, '')
    $moved = $moved.Replace('      - name: Rust format', ($r250Layout + [Environment]::NewLine + '      - name: Rust format'))
    $caught = $false
    try { Assert-NativeCi $moved } catch { $caught = $true }
    if (-not $caught) { throw 'R250_MISPLACED_NATIVE_GATE_ACCEPTED' }
    $skipped = $nativeFixture.Replace($r250Step, ($r250Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R250_SKIPPED_NATIVE_GATE_ACCEPTED' }
    $r250Marker = "          Write-Output 'R250_NATIVE_UNWIND_CI_PASS'"
    $withoutMarker = $nativeFixture.Replace($r250Marker, '')
    if ($withoutMarker -ceq $nativeFixture) { throw 'R250_MARKER_FIXTURE_MISSING' }
    $caught = $false
    try { Assert-NativeCi $withoutMarker } catch { $caught = $true }
    if (-not $caught) { throw 'R250_NATIVE_WITNESS_REMOVAL_ACCEPTED' }
    Write-Output 'R250_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=6'
    $r253Step = '      - name: R253 first-hop redacted import coverage differential'
    $r253Cmd = '          $firstHop = @(& cargo.exe test --locked --offline --test import_symbols r253_first_hop_coverage_is_redacted_and_never_admits_guest_execution -- --exact --nocapture --test-threads=1)'
    $r253Throw = '            throw ''R253_NATIVE_FIRST_HOP_ORACLE_FAILED'''
    foreach ($drop in @($r253Step, $r253Cmd, $r253Throw)) {
        if (-not $nativeFixture.Contains($drop)) { throw 'R253_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R253_MANDATORY_CI_CONTRACT_BYPASSED ' + $drop) }
    }
    $skipped = $nativeFixture.Replace($r253Step, ($r253Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R253_SKIPPED_CI_STEP_ACCEPTED' }
    Write-Output 'R253_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=4'
    # R255 first-uncovered coordinate evidence must be a distinct enabled CI gate.
    $r255CoordinateStep = '      - name: R255 first-uncovered import-coordinate differential'
    $r255CoordinateCmd = '          $uncovered = @(& cargo.exe test --locked --offline --test import_symbols r255_first_non_candidate_location_is_redacted_and_never_admits_guest_code -- --exact --nocapture --test-threads=1)'
    $r255CoordinateThrow = '            throw ''R255_NATIVE_FIRST_DIFFERENCE_FAILED'''
    foreach ($drop in @($r255CoordinateStep, $r255CoordinateCmd, $r255CoordinateThrow)) {
        if (-not $nativeFixture.Contains($drop)) { throw 'R255_COORDINATE_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R255_COORDINATE_CI_BYPASS ' + $drop) }
    }
    $skip = $nativeFixture.Replace($r255CoordinateStep, ($r255CoordinateStep + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $skip } catch { $caught = $true }
    if (-not $caught) { throw 'R255_COORDINATE_DISABLED_CI_ACCEPTED' }
    $noMarker = $nativeFixture.Replace("          Write-Output 'R255_FIRST_UNCOVERED_NATIVE_CI_PASS'", '')
    $caught = $false
    try { Assert-NativeCi $noMarker } catch { $caught = $true }
    if (-not $caught) { throw 'R255_COORDINATE_MISSING_MARKER_ACCEPTED' }
    Write-Output 'R255_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=5'
    # R255 test-first fail-open: the real contract test command and five
    # negative/positive witnesses must be required in native Windows CI.
    $r255Step = '      - name: R255 source-bound import contract audit differential'
    $r255Cmd = '          $audit = @(& cargo.exe test --locked --offline --test import_contracts -- --nocapture --test-threads=1)'
    $r255Marker = '              ''R253_CONTRACT_FIRST_GAP_CLI_PASS'','
    $r255Throw = '              throw (''R255_IMPORT_CONTRACT_WITNESS_MISSING '' + $marker)'
    foreach ($removed in @($r255Step, $r255Cmd, $r255Marker, $r255Throw)) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R255_MUTANT_NOT_APPLIED' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R255_CONTRACT_CI_FAIL_OPEN ' + $removed) }
    }
    $r255Skipped = $nativeFixture.Replace(
        $r255Step, ($r255Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $r255Skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R255_DISABLED_CONTRACT_STEP_ACCEPTED' }
    Write-Output 'R255_CONTRACT_CI_NEGATIVES_PASS cases=5'
    # R256 GREEN: removal of any one typed API-set witness, or its
    # native success marker, must be rejected by the real AST gate.
    $r256Witnesses = @(
        "              'R256_APISET_BOOST_FIRST_IMPORT_PASS',"
        "              'R256_APISET_CASE_VERSION_DIFFERENTIAL_PASS',"
        "              'R256_ALL_KNOWN_APISET_STILL_NO_BOOT_PASS',"
        "              'R256_APISET_ORDINAL_NO_INFERRED_NAME_PASS',"
        "              'R256_APISET_LATE_INVALID_NO_PARTIAL_REPORT_PASS'"
        "          Write-Output 'R256_APISET_TYPED_CONTRACT_CI_PASS cases=5'"
    )
    foreach ($removed in $r256Witnesses) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R256_MUTANT_NOT_APPLIED' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R256_APISET_CI_FAIL_OPEN ' + $removed) }
    }
    Write-Output 'R256_APISET_CI_NEGATIVES_PASS cases=6'
    # R257: source-bound real Win64 contract markers must survive in their native step.
    $r257Witnesses = @(
        "              'R257_APISET_PID_TID_SHARED_FIRST_HOP_PASS',"
        "              'R257_APISET_PID_TID_NEGATIVES_PASS'"
        "          Write-Output 'R257_APISET_PID_TID_CI_PASS cases=2'"
    )
    foreach ($removed in $r257Witnesses) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R257_CI_FIXTURE_NOT_APPLIED' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R257_APISET_CI_FAIL_OPEN ' + $removed) }
    }
    Write-Output 'R257_APISET_CI_NEGATIVES_PASS cases=3'
    # R257 RED controls: command loss, marker loss, throw loss and disabled step.
    $r257Step = '      - name: R257 read-only external runtime observer selftest'
    $r257Cmd = '          $probe = @(& pwsh -NoProfile -NonInteractive -File ./tests/r257-victory-live.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
    $r257Marker = 'R257_NATIVE_OBSERVER_CONTRACT_PASS cases=5'
    $r257Throw = '            throw ''R257_OBSERVER_CI_SELFTEST_FAILED'''
    foreach ($drop in @($r257Step, $r257Cmd, $r257Marker, $r257Throw)) {
        if (-not $nativeFixture.Contains($drop)) { throw 'R257_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($drop, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R257_NATIVE_CI_FAIL_OPEN ' + $drop) }
    }
    $skipped = $nativeFixture.Replace($r257Step,
        ($r257Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R257_DISABLED_NATIVE_OBSERVER_STEP_ACCEPTED' }
    Write-Output 'R257_NATIVE_CI_NEGATIVES_PASS cases=5'
    # R258 GREEN: removing or disabling the native WER witness must
    # fail the same parser/AST gate used on the checked-in workflow.
    $r258Step = '      - name: R258 bounded WER fail-fast signature differential'
    $r258Command = '          $wer = @(& pwsh -NoProfile -NonInteractive -File ./tests/r258-wer-crash.ps1 -RepoRoot $env:GITHUB_WORKSPACE)'
    $r258Marker = 'R258_NATIVE_WER_CONTRACT_PASS cases=9'
    $r258Throw = '            throw ''R258_WER_CI_DIFFERENTIAL_FAILED'''
    foreach ($removed in @($r258Step, $r258Command, $r258Marker, $r258Throw)) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R258_NATIVE_WER_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R258_WER_NATIVE_CI_FAIL_OPEN ' + $removed) }
    }
    $r258Skipped = $nativeFixture.Replace($r258Step,
        ($r258Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $r258Skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R258_WER_DISABLED_CI_ACCEPTED' }
    Write-Output 'R258_WER_NATIVE_CI_NEGATIVES_PASS cases=5'
    # R259: removing either native Win64 call witness, the required throw
    # or the step-local successful assertion must be caught by the AST gate.
    $r259Mutants = @(
        "              'R259_APISET_NATIVE_TWO_IMPORT_PASS',"
        "              'R259_APISET_NEGATIVE_PASS mutants=7 oversized=1',"
        "              'R259_APISET_LIFETIMES_PASS serial=256 parallel=256'"
        '              throw (''R259_REQUIRED_MARKER_MISSING '' + $marker)'
        "          Write-Output 'R259_APISET_NATIVE_CI_PASS cases=3'"
    )
    foreach ($removed in $r259Mutants) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R259_MUTANT_NOT_APPLIED' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R259_NATIVE_CI_FAIL_OPEN ' + $removed) }
    }
    Write-Output 'R259_NATIVE_CI_NEGATIVES_PASS cases=5'

    # R261: mutation controls must reject name, command, throw, witnesses and skip.
    $r261Step = '      - name: R261 bounded live DXGI telemetry differential'
    $r261Command = '          $live = @(& cargo.exe test --locked --offline --test r256_gpu_fence_trace r261_ -- --nocapture --test-threads=1)'
    $r261Throw = '            throw ''R261_GPU_LIVE_CI_FAILED'''
    $r261Guard = 'R261_LIVE_DXGI_FIELDS_REJECTED cases=4'
    $r261OverBudget = 'R261_LIVE_OVERBUDGET_ALLOWED cases=1'
    foreach ($removed in @($r261Step, $r261Command, $r261Throw, $r261Guard, $r261OverBudget)) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R261_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R261_NATIVE_CI_FAIL_OPEN ' + $removed) }
    }
    $disabled = $nativeFixture.Replace($r261Step,
        ($r261Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R261_NATIVE_DISABLED_STEP_ACCEPTED' }
    Write-Output 'R261_NATIVE_CI_NEGATIVES_PASS cases=6'
    # R264: required command, markers, throw and enabled status must fail closed.
    $r264Step = '      - name: R264 public API-set loader first-gap differential'
    $r264Cmd = '          $apiSetProbe = @(& cargo.exe test --locked --offline --test import_contracts r264_ -- --nocapture --test-threads=1)'
    $r264Throw = '            throw ''R264_APISET_NATIVE_CI_FAILED'''
    $r264Single = 'R264_SINGLE_SCAN_FIRST_GAP_PASS'
    $r264Version2 = 'R264_APISET_LOADER_NAME_ONLY_PASS'
    $r264Version0 = 'R264_V110_PUBLIC_APISET_LOADER_PASS'
    $r264Negative = 'R264_APISET_CASE_MODULE_ORDINAL_NEGATIVES_PASS cases=4'
    $r264Malformed = 'R264_CORRUPT_IAT_NO_PARTIAL_OBSERVATION_PASS'
    $r264Success = "          Write-Output 'R264_APISET_NATIVE_CI_PASS'"
    foreach ($removed in @($r264Step, $r264Cmd, $r264Throw, $r264Single,
        $r264Version2, $r264Version0, $r264Negative, $r264Malformed, $r264Success)) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R264_NATIVE_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R264_NATIVE_CI_FAIL_OPEN ' + $removed) }
    }
    $r264Disabled = $nativeFixture.Replace($r264Step,
        ($r264Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $r264Disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R264_NATIVE_CI_DISABLED_STEP_ACCEPTED' }
    Write-Output 'R264_NATIVE_CI_NEGATIVES_PASS cases=10'
    # R263: fail-closed mutants of the real named Windows source gate.
    $r263Step = '      - name: R263 bounded first-gap host export name differential'
    $r263Cmd = '          $hostProbe = @(& cargo.exe test --locked --offline --test import_contracts r26 -- --nocapture --test-threads=1)'
    $r263Throw = '            throw ''R263_HOST_NAME_CI_FAILED'''
    $r263Positive = 'R263_PUBLIC_HOST_NAME_ONLY_PASS'
    $r263Negatives = 'R263_WRONG_CASE_MODULE_ORDINAL_REJECTED cases=3'
    $r263Malformed = 'R263_LATE_CORRUPT_IAT_NO_RECEIPT_PASS'
    $r263Success = "          Write-Output 'R263_FIRST_GAP_HOST_NAME_CI_PASS'"
    foreach ($removed in @($r263Step, $r263Cmd, $r263Throw, $r263Positive,
        $r263Negatives, $r263Malformed, $r263Success)) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R263_NATIVE_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R263_NATIVE_CI_FAIL_OPEN ' + $removed) }
    }
    $r263Disabled = $nativeFixture.Replace($r263Step,
        ($r263Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $r263Disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R263_NATIVE_CI_DISABLED_ACCEPTED' }
    Write-Output 'R263_NATIVE_CI_NEGATIVES_PASS cases=8'
    # R264: the same required R263/R264 step must verify the one-pass
    # count and late-invalid IAT negative; omission is not a green test.
    foreach ($witness in @('R264_SINGLE_VALIDATED_IMPORT_PASS',
        'R264_LATE_INVALID_IAT_NO_ADVISORY_PASS')) {
        if (-not $nativeFixture.Contains($witness)) { throw 'R264_NATIVE_FIXTURE_DRIFT' }
        $missing = $nativeFixture.Replace($witness, '')
        $caught = $false
        try { Assert-NativeCi $missing } catch { $caught = $true }
        if (-not $caught) { throw ('R264_NATIVE_CI_FAIL_OPEN ' + $witness) }
    }
    Write-Output 'R264_NATIVE_CI_NEGATIVES_PASS cases=2'
    # R260: fail closed if the native test, exception witness, CLI witness,
    # rejection witness or throw disappears, or the whole step is disabled.
    $r260Step = '      - name: R260 bounded x64 minidump and CLI differential'
    $r260Cmd = '          $dump = @(& cargo.exe test --locked --offline --test minidump_fault -- --nocapture --test-threads=1)'
    $r260Mark = 'R260_MINIDUMP_SYNTHETIC_PASS cases=9 negatives=8'
    $r260Cli = 'R260_MINIDUMP_CLI_ROUNDTRIP_PASS'
    $r260Reject = 'R260_MINIDUMP_CLI_BAD_MAGIC_REJECTED_PASS'
    $r260Throw = '            throw ''R260_MINIDUMP_CI_DIFFERENTIAL_FAILED'''
    foreach ($removed in @($r260Step, $r260Cmd, $r260Mark, $r260Cli, $r260Reject, $r260Throw)) {
        if (-not $nativeFixture.Contains($removed)) { throw 'R260_MINIDUMP_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($removed, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R260_MINIDUMP_CI_FAIL_OPEN ' + $removed) }
    }
    $r260Skipped = $nativeFixture.Replace($r260Step,
        ($r260Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $r260Skipped } catch { $caught = $true }
    if (-not $caught) { throw 'R260_MINIDUMP_DISABLED_CI_ACCEPTED' }
    Write-Output 'R260_MINIDUMP_NATIVE_CI_NEGATIVES_PASS cases=7'
    # R262 native test step cannot be omitted, disabled, or reduced to an
    # advisory "PASS" without executing both the positive and negative paths.
    $r262Step = '      - name: R262 sparse PE image header-only native differential'
    $r262Missing = @(
        $r262Step
        '          $sparse = @(& cargo.exe test --locked --offline --test sparse_layout -- --nocapture --test-threads=1)'
        '            throw ''R262_SPARSE_NATIVE_CI_FAILED'''
        'R262_LARGE_LAYOUT_CLI_PASS'
        'R262_SPARSE_NEGATIVES_PASS cases=7'
        'R262_HEADER_ONLY_PLAN_PASS file_virtual=1073741824 header_read_limit=2048'
        'R262_REORDERED_NONOVERLAP_PASS'
        '          Write-Output ''R262_SPARSE_NATIVE_CI_PASS cases=4'''
    )
    foreach ($missing in $r262Missing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R262_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R262_SPARSE_CI_FAIL_OPEN ' + $missing) }
    }
    $disabled = $nativeFixture.Replace(
        $r262Step,
        ($r262Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R262_SPARSE_DISABLED_STEP_ACCEPTED' }
    Write-Output 'R262_SPARSE_NATIVE_CI_NEGATIVES_PASS cases=9'
    # R264: require one real, enabled native VM test and four exact witnesses.
    $r264Step = '      - name: R264 Windows sparse virtual memory ownership differential'
    $r264Missing = @(
        $r264Step
        '          $vm = @(& cargo.exe test --locked --offline --test sparse_vm -- --nocapture --test-threads=1)'
        '            throw ''R264_SPARSE_VM_NATIVE_CI_FAILED'''
        'R264_VIRTUAL_RESERVE_SELECTIVE_COMMIT_PASS reserved=201326592 committed=8192'
        'R264_PRECOMMIT_FAIL_CLOSED_PASS negatives=7'
        'R264_MALFORMED_RESERVATION_REJECTED cases=5'
        'R264_RELEASE_CYCLES_PASS cycles=32 guest_executed=0'
        '          Write-Output ''R264_SPARSE_VM_NATIVE_CI_PASS cases=4'''
    )
    foreach ($missing in $r264Missing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R264_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R264_NATIVE_CI_FAIL_OPEN ' + $missing) }
    }
    $disabled = $nativeFixture.Replace(
        $r264Step,
        ($r264Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabled } catch { $caught = $true }
    if (-not $caught) { throw 'R264_NATIVE_CI_DISABLED_ACCEPTED' }
    Write-Output 'R264_NATIVE_CI_NEGATIVES_PASS cases=9'
    # R266: intentionally corrupt each required native witness or CI control.
    $r266Step = '      - name: R266 sparse PE raw-byte Win32 read-only differential'
    $r266Missing = @(
        $r266Step
        '          $rawPages = @(& cargo.exe test --locked --offline --test sparse_raw_pages -- --nocapture --test-threads=1)'
        '            throw ''R266_NATIVE_RAW_PAGE_CI_FAILED'''
        'R266_RAW_PAGE_ORACLE_PASS reserved=201326592 committed=12288 pages=3 guest_executed=0'
        'R266_FILE_METADATA_NEGATIVES_PASS cases=5'
        'R266_PAGE_PRECOMMIT_NEGATIVES_PASS cases=7'
        'R266_PAGE_COPY_RELEASE_PASS cycles=64 guest_executed=0'
        '          Write-Output ''R266_NATIVE_RAW_PAGE_CI_PASS cases=4'''
    )
    foreach ($missing in $r266Missing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R266_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R266_NATIVE_CI_FAIL_OPEN ' + $missing) }
    }
    $disabledR266 = $nativeFixture.Replace(
        $r266Step,
        ($r266Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabledR266 } catch { $caught = $true }
    if (-not $caught) { throw 'R266_NATIVE_CI_DISABLED_ACCEPTED' }
    Write-Output 'R266_NATIVE_CI_NEGATIVES_PASS cases=9'
    # R268: mutation check includes direct native command, three independent
    # evidence markers, guard throw, success receipt and disabled-step bypass.
    $r268Step = '      - name: R268 exact PE Win64 six-argument indirect IAT differential'
    $r268Missing = @(
        $r268Step
        '          $sixArgs = @(& cargo.exe test --locked --offline --test six_arg_import -- --nocapture --test-threads=1)'
        'R268_SIX_ARG_IAT_NATIVE_PASS cases=10'
        'R268_SIX_ARG_MUTANTS_REJECTED cases=12'
        'R268_SIX_ARG_LIFETIME_PASS iterations=32'
        '            throw ''R268_SIX_ARG_NATIVE_CI_FAILED'''
        '          Write-Output ''R268_SIX_ARG_CI_PASS cases=3'''
    )
    foreach ($missing in $r268Missing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R268_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R268_NATIVE_CI_FAIL_OPEN ' + $missing) }
    }
    $disabledR268 = $nativeFixture.Replace(
        $r268Step,
        ($r268Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabledR268 } catch { $caught = $true }
    if (-not $caught) { throw 'R268_NATIVE_CI_DISABLED_ACCEPTED' }
    Write-Output 'R268_NATIVE_CI_NEGATIVES_PASS cases=8'
    # R269: a green test must not pass from a broader wildcard or
    # from a different count sharing the original numeric prefix.
    $exactR268Witness = '($sixArgs -cnotcontains ''test r268_six_win64_arguments_survive_indirect_iat_call ... R268_SIX_ARG_IAT_NATIVE_PASS cases=10'')'
    if (-not $nativeFixture.Contains($exactR268Witness)) { throw 'R269_EXACT_FIXTURE_DRIFT' }
    foreach ($weakened in @(
        '($sixArgs -cnotcontains ''test r268_six_win64_arguments_survive_indirect_iat_call ... R268_SIX_ARG_IAT_NATIVE_PASS cases=100'')',
        '(($sixArgs -join [Environment]::NewLine) -notlike ''*R268_SIX_ARG_IAT_NATIVE_PASS cases=10*'')'
    )) {
        $mutant = $nativeFixture.Replace($exactR268Witness, $weakened)
        $caught = $false
        try { Assert-NativeCi $mutant } catch {
            $caught = $_.Exception.Message -like 'R269_NATIVE_CI_EXACT_WITNESS_MISSING *'
        }
        if (-not $caught) { throw 'R269_EXACT_WITNESS_FAIL_OPEN' }
    }
    Write-Output 'R269_EXACT_WITNESS_NEGATIVES_PASS cases=2'
    # R269: exact command, three outcome markers, exit guard and disabled
    # step are all tested as independent contract-breaking mutations.
    $r269Step = '      - name: R269 fixed PE owned Win64 thread IAT differential'
    $r269Missing = @(
        $r269Step
        '          $ownedThread = @(& cargo.exe test --locked --offline --test owned_thread_import -- --nocapture --test-threads=1)'
        'R269_GUEST_IAT_OWNED_THREAD_PASS cases=4'
        'R269_GUEST_IAT_NEGATIVES_PASS cases=15'
        'R269_GUEST_IAT_THREAD_LIFETIME_PASS iterations=32'
        '            throw ''R269_OWNED_THREAD_IAT_CI_FAILED'''
        '          Write-Output ''R269_OWNED_THREAD_IAT_NATIVE_CI_PASS cases=3'''
    )
    foreach ($missing in $r269Missing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R269_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R269_NATIVE_CI_FAIL_OPEN ' + $missing) }
    }
    $disabledR269 = $nativeFixture.Replace(
        $r269Step,
        ($r269Step + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $disabledR269 } catch { $caught = $true }
    if (-not $caught) { throw 'R269_NATIVE_CI_DISABLED_ACCEPTED' }
    Write-Output 'R269_NATIVE_CI_NEGATIVES_PASS cases=8'
    # R269: native fault marker cannot become a PASS through a disabled step,
    # missing command, absent witness or removed top-level throw.
    $r269GpuStep = '      - name: R269 native GPU failure witness differential'
    $r269GpuMissing = @(
        $r269GpuStep
        '          $fault = @(& cargo.exe test --locked --offline --test r256_gpu_fence_trace r269_native_gpu_failure_cannot_hide_behind_complete_success_receipt -- --exact --nocapture --test-threads=1)'
        'R269_GPU_FAULT_WITNESS_NEGATIVES_PASS cases=10'
        '            throw ''R269_NATIVE_GPU_FAULT_CI_FAILED'''
        '          Write-Output ''R269_NATIVE_GPU_FAULT_CI_PASS'''
    )
    foreach ($missing in $r269GpuMissing) {
        if (-not $nativeFixture.Contains($missing)) { throw 'R269_GPU_SELFTEST_FIXTURE_DRIFT' }
        $mutant = $nativeFixture.Replace($missing, '')
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $true }
        if (-not $caught) { throw ('R269_NATIVE_GPU_FAULT_CI_FAIL_OPEN ' + $missing) }
    }
    $r269GpuDisabled = $nativeFixture.Replace(
        $r269GpuStep,
        ($r269GpuStep + [Environment]::NewLine + '        if: false'))
    $caught = $false
    try { Assert-NativeCi $r269GpuDisabled } catch { $caught = $true }
    if (-not $caught) { throw 'R269_NATIVE_GPU_FAULT_CI_DISABLED_ACCEPTED' }
    Write-Output 'R269_NATIVE_GPU_FAULT_CI_NEGATIVES_PASS cases=6'
    # R242 test-first: static native CI gates must reject PowerShell early success
    # even when the required command remains as source text in its named step.
    $r242Transfers = @(
        @{ Name = 'before-exit'; Statement = '          exit 0'; After = $false }
        @{ Name = 'nested-if'; Statement = '          if ($true) { exit 0 }'; After = $false }
        @{ Name = 'semicolon-exit'; Statement = '          $null = 1; exit 0'; After = $false }
        @{ Name = 'before-return'; Statement = '          return'; After = $false }
        @{ Name = 'nested-return'; Statement = '          if ($true) { return }'; After = $false }
        @{ Name = 'after-command'; Statement = '          exit 0'; After = $true }
        @{ Name = 'masked-if'; Statement = '          if ($LASTEXITCODE -ne 0) { exit 0 }'; After = $true }
    )
    $r242Rejected = 0
    foreach ($case in $r242Transfers) {
        $replacement = if ($case.After) { $r236Command + [Environment]::NewLine + $case.Statement } else { $case.Statement + [Environment]::NewLine + $r236Command }
        $mutant = $nativeFixture.Replace($r236Command, $replacement)
        if ($mutant -ceq $nativeFixture) { throw 'R242_NATIVE_FIXTURE_NOT_MUTATED' }
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $_.Exception.Message -like 'R242_NATIVE_SCRIPT_EARLY_SUCCESS *' }
        if (-not $caught) { throw ('R242_NATIVE_CONTROL_TRANSFER_ACCEPTED case=' + $case.Name) }
        $r242Rejected++
    }
    # Source strings containing exit/return are not PowerShell control transfers.
    $r242Safe = $nativeFixture.Replace($r236Command, ('          Write-Output ''literal exit 0 and return''' + [Environment]::NewLine + $r236Command))
    Assert-NativeCi $r242Safe
    Write-Output ('R242_NATIVE_AST_CONTROL_TRANSFER_REJECTED cases=' + $r242Rejected + ' literal_control=1')
    # R244 RED: a required command must be a top-level executable assignment.
    # Raw text and a parsed script without exit/return do not establish reachability.
    $r244Mutants = @(
        @{ Name = 'false-branch'; Code = ('          if ($false) {' + [Environment]::NewLine + $r236Command + [Environment]::NewLine + '          }') }
        @{ Name = 'inert-here-string'; Code = ("          `$unused = @'" + [Environment]::NewLine + $r236Command + [Environment]::NewLine + "          '@") }
        @{ Name = 'unused-function'; Code = ('          function NeverCalled {' + [Environment]::NewLine + $r236Command + [Environment]::NewLine + '          }') }
    )
    $r244Rejected = 0
    foreach ($case in $r244Mutants) {
        $mutant = $nativeFixture.Replace($r236Command, $case.Code)
        if ($mutant -ceq $nativeFixture) { throw 'R244_MUTANT_NOT_APPLIED' }
        $caught = $false
        try { Assert-NativeCi $mutant } catch { $caught = $_.Exception.Message -like 'R244_NATIVE_REQUIRED_COMMAND_NOT_TOPLEVEL *' }
        if (-not $caught) { throw ('R244_NATIVE_UNREACHABLE_COMMAND_ACCEPTED case=' + $case.Name) }
        $r244Rejected++
    }
    # Control: the original fixture must retain a real top-level invocation.
    Assert-NativeCi $nativeFixture
    Write-Output ('R244_NATIVE_TOPLEVEL_COMMAND_REJECTED cases=' + $r244Rejected + ' positive=1')
    # Both controls must be rejected by Assert-NativeCi, not merely mentioned.
    $r244Marker = "              'R244_FAIL_CLOSED_DIFFERENTIAL_PASS negatives=4 positive=1',"
    $without = $nativeFixture.Replace($r244Marker, '')
    if ($without -ceq $nativeFixture) { throw 'R244_FIXTURE_MARKER_MISSING' }
    $caught = $false
    try { Assert-NativeCi $without } catch { $caught = $true }
    if (-not $caught) { throw 'R244_REMOVED_MARKER_ACCEPTED' }
    $moved = $without.Replace('      - name: Rust format',
                              ($r244Marker + [Environment]::NewLine + '      - name: Rust format'))
    $caught = $false
    try { Assert-NativeCi $moved } catch { $caught = $true }
    if (-not $caught) { throw 'R244_CROSS_STEP_MARKER_ACCEPTED' }
    Write-Output 'R244_NATIVE_CI_MARKER_NEGATIVES_PASS cases=2'
    # R246 test-first: the required native command must not be skipped by an
    # implicit loop control transfer which can exit pwsh successfully.
    $r246Cases = @(
        @{ Name = 'before-break'; Statement = '          break'; After = $false }
        @{ Name = 'before-continue'; Statement = '          continue'; After = $false }
        @{ Name = 'nested-break'; Statement = '          if ($true) { break }'; After = $false }
        @{ Name = 'nested-continue'; Statement = '          if ($true) { continue }'; After = $false }
        @{ Name = 'after-break'; Statement = '          break'; After = $true }
        @{ Name = 'after-continue'; Statement = '          continue'; After = $true }
    )
    $r246Rejected = 0
    foreach ($case in $r246Cases) {
        $replacement = if ($case.After) {
            $r236Command + [Environment]::NewLine + $case.Statement
        } else {
            $case.Statement + [Environment]::NewLine + $r236Command
        }
        $mutant = $nativeFixture.Replace($r236Command, $replacement)
        if ($mutant -ceq $nativeFixture) { throw 'R246_NATIVE_FIXTURE_NOT_MUTATED' }
        $caught = $false
        try { Assert-NativeCi $mutant } catch {
            $caught = $_.Exception.Message -like 'R246_NATIVE_SCRIPT_EARLY_TRANSFER *'
        }
        if (-not $caught) { throw ('R246_NATIVE_CONTROL_TRANSFER_ACCEPTED case=' + $case.Name) }
        $r246Rejected++
    }
    $r246Safe = $nativeFixture.Replace($r236Command, (
        '          Write-Output ''literal break continue''' + [Environment]::NewLine + $r236Command))
    Assert-NativeCi $r246Safe
    Write-Output ('R246_NATIVE_BREAK_CONTINUE_REJECTED cases=' + $r246Rejected + ' literal_control=1')
    Write-Output 'R235_CI_BINDING_NEGATIVES_PASS cases=15'
    Write-Output 'R230_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=9'
    Write-Output 'R233_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=11'
    Write-Output 'R234_NATIVE_CI_CONTRACT_NEGATIVES_PASS cases=13'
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
