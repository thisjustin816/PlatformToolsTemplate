<#
.SYNOPSIS
Keeps a product's status current in the background while the menu is open.

.DESCRIPTION
Reading status can take a second when Docker is slow, so a thread job does it. The returned hashtable
is shared with the job: Status, Problem and Version, which goes up whenever they change. Set Refresh to
read the status again at once, and Stop to end the job.
#>
function Start-StatusWatch {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Starts a read-only helper of the menu.'
    )]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSReviewUnusedParameter', 'Product',
        Justification = 'The thread job reads the parameter through $using:.'
    )]
    [CmdletBinding()]
    [OutputType([Collections.Hashtable])]
    param(
        [Parameter(Mandatory)]
        [PSTypeName('PlatformTools.Product')]
        $Product
    )

    $module = $ExecutionContext.SessionState.Module
    $watch = [Collections.Hashtable]::Synchronized(@{ Status = @(); Problem = ''; Version = 0; Stop = $false })
    $manifest = Join-Path $module.ModuleBase "$($module.Name).psd1"
    $watch.Job = Start-ThreadJob -ScriptBlock {
        $shared = $using:watch
        $definition = $using:Product
        Import-Module -Name $using:manifest
        $previous = $null
        while (-not $shared.Stop) {
            $problems = $null
            try {
                $status = @(Get-PltfProductStatus -Product $definition.Name -ConfigRoot $definition.ConfigRoot `
                        -ErrorAction SilentlyContinue -ErrorVariable problems)
            }
            catch {
                $status = @()
                $problems = @($_)
            }
            $problem = $problems ? ([String]$problems[-1] -split '\r?\n')[0] : ''
            $current = ConvertTo-Json -InputObject @($status, $problem) -Depth 4
            if ($current -cne $previous) {
                $shared.Status = $status
                $shared.Problem = $problem
                $shared.Version++
                $previous = $current
            }
            $shared.Refresh = $false
            for ($wait = 0; $wait -lt 10 -and -not ($shared.Stop -or $shared.Refresh); $wait++) {
                Start-Sleep -Milliseconds 200
            }
        }
    }
    $watch
}
