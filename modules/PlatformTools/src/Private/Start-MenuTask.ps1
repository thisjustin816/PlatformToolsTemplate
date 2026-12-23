<#
.SYNOPSIS
Runs one of this module's commands in its own process, with its output added to a log.

.DESCRIPTION
A separate process keeps the command's output off the menu's screen, whatever way it is written, and
lets the menu stop it. The log starts with the command, so the user can run it without the menu.
Call Update-MenuTask until the task has a Result: succeeded, failed or stopped.
#>
function Start-MenuTask {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'The user picks the action in the menu.'
    )]
    [CmdletBinding()]
    [OutputType([Collections.Hashtable])]
    param(
        [Parameter(Mandatory)]
        [String]$Product,

        [Parameter(Mandatory)]
        [String]$Name,

        [Parameter(Mandatory)]
        [String]$Command
    )

    $directory = Join-Path (Get-StateDirectory -Product $Product) 'history'
    $null = New-Item -ItemType Directory -Path $directory -Force
    Get-ChildItem -LiteralPath $directory -Filter '*.log' -File | Sort-Object -Property Name -Descending |
        Select-Object -Skip 19 | Remove-Item -Force -Confirm:$false
    $path = Join-Path $directory "$([DateTime]::Now.ToString('yyyyMMdd-HHmmss')) $Name.log"
    Set-Content -LiteralPath $path -Value "> $Command" -Encoding utf8NoBOM

    $module = $ExecutionContext.SessionState.Module
    $manifest = (Join-Path $module.ModuleBase "$($module.Name).psd1") -replace "'", "''"
    # Fixed width, because tables would otherwise be cut to the width of a console it does not have.
    $script = "`$ErrorActionPreference = 'Stop'; Import-Module -Name '$manifest'; $Command | Out-String -Width 160"
    $environment = @{}
    foreach ($entry in [Environment]::GetEnvironmentVariables().GetEnumerator()) {
        $environment[$entry.Key] = $entry.Value
    }
    $cancellation = [Threading.CancellationTokenSource]::new()
    $task = Start-CommandJob `
        -Name $Name `
        -Command ([PSCustomObject]@{
            FilePath         = [Environment]::ProcessPath
            ArgumentList     = [String[]]@('-NoProfile', '-NonInteractive', '-Command', $script)
            WorkingDirectory = $directory
        }) `
        -Environment $environment `
        -CancellationToken $cancellation.Token `
        -LogPath $path
    $task.Cancellation = $cancellation
    $task
}
