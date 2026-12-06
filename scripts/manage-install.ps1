[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateSet('install', 'upgrade', 'repair', 'check')]
    [string] $Mode,

    [Parameter(Mandatory)]
    [string] $ProfileDir,

    [string] $RuntimeDir,
    [string] $SourceDir,
    [string] $PythonPath,
    [string] $DshInstallDir,
    [string] $StatusPath,
    [switch] $Apply
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false

if ($DshInstallDir) {
    $node = Join-Path (Resolve-Path -LiteralPath $DshInstallDir).Path 'resources/runtime/primary-runtime/dependencies/node/bin/node.exe'
} else {
    $node = Join-Path $env:USERPROFILE '.dsh/dsh-runtimes/dsh-primary-runtime/dependencies/node/bin/node.exe'
}
if (-not (Test-Path -LiteralPath $node -PathType Leaf)) {
    throw 'DSH bundled runtime could not be found. Pass -DshInstallDir with the DeepSeek Harness installation folder.'
}

if ($Mode -eq 'check') {
    if (-not $StatusPath -or $Apply -or $RuntimeDir -or $SourceDir -or $PythonPath) {
        throw 'Check mode requires -StatusPath and accepts -ProfileDir and -DshInstallDir.'
    }
    $entry = Join-Path $PSScriptRoot '../dsh-wdc-computer-use/lib/check-install.js'
    $arguments = @('--profile', $ProfileDir, '--status', $StatusPath)
} else {
    if (-not $RuntimeDir -or $StatusPath) {
        throw 'Install, upgrade and repair require -RuntimeDir. Use -StatusPath in check mode.'
    }
    $entry = Join-Path $PSScriptRoot 'manage-install.mjs'
    $arguments = @('--mode', $Mode, '--profile', $ProfileDir, '--runtime', $RuntimeDir)
    if ($SourceDir) { $arguments += @('--source', $SourceDir) }
    if ($PythonPath) { $arguments += @('--python', $PythonPath) }
    if ($Apply) { $arguments += '--apply' }
}

$previousNodeOptions = [Environment]::GetEnvironmentVariable('NODE_OPTIONS', 'Process')
$previousNodePath = [Environment]::GetEnvironmentVariable('NODE_PATH', 'Process')
try {
    [Environment]::SetEnvironmentVariable('NODE_OPTIONS', $null, 'Process')
    [Environment]::SetEnvironmentVariable('NODE_PATH', $null, 'Process')
    & $node $entry @arguments
    $result = $LASTEXITCODE
} finally {
    [Environment]::SetEnvironmentVariable('NODE_OPTIONS', $previousNodeOptions, 'Process')
    [Environment]::SetEnvironmentVariable('NODE_PATH', $previousNodePath, 'Process')
}
exit $result
