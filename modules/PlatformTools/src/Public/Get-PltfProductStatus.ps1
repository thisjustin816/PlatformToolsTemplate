<#
.SYNOPSIS
Lists a product's background services and local resources.

.DESCRIPTION
Returns the services of the product's background run, then asks each local binding module the product
uses for the resources it runs for the product, including resources kept with
Start-PltfProduct -KeepResources. A service's State is starting, running, failed or exited, and Message
says why a run failed. A foreground run shows only its resources.

.PARAMETER Product
Product name.

.PARAMETER ConfigRoot
Configuration directory that holds products/.

.PARAMETER AsJson
Returns the status as JSON.

.EXAMPLE
Get-PltfProductStatus -Product example
#>
function Get-PltfProductStatus {
    [CmdletBinding()]
    [OutputType([PSCustomObject], [String])]
    param(
        [Parameter(Mandatory)]
        [String]$Product,

        [String]$ConfigRoot,

        [Switch]$AsJson
    )

    $definition = Get-PltfProduct -Name $Product -ConfigRoot $ConfigRoot
    $run = Get-RunRecord -Product $definition.Name
    $logs = Join-Path (Get-StateDirectory -Product $definition.Name) 'logs'
    $services = @(foreach ($service in $run.Services) {
            [PSCustomObject]@{
                PSTypeName = 'PlatformTools.ServiceStatus'
                Product    = $definition.Name
                Component  = $service.Component
                Using      = $service.Using
                State      = $run.State -in @('failed', 'exited') ? $run.State : $service.State
                Ports      = $service.Port ? "127.0.0.1:$($service.Port)" : ''
                LogPath    = Join-Path $logs "$($service.Component).log"
                Message    = $run.Error
            }
        })
    $resources = @(foreach ($extension in Get-LocalExtension -Product $definition) {
            try { & "$($extension.Name)\Get-LocalResourceStatus" -Product $definition.Name }
            catch {
                $failure = $_
                # Not terminating, so the services are still reported when Docker, for example, is stopped.
                Write-Error -Message "Could not list $($extension.Name) resources: $($failure.Exception.Message)"
            }
        })
    $status = $services + $resources
    if ($AsJson) { return ConvertTo-Json -InputObject $status -Depth 5 }
    $status | Write-Output
}
