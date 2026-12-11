<#
.SYNOPSIS
Finds and imports the extension module that handles a stack, local resource or cloud.

.DESCRIPTION
Searches PSModulePath for modules named PlatformTools.* whose manifest declares the requested kind
and name under PrivateData:

- Provider: PlatformToolsProvider.Stack, for building, testing and running services.
- Local: PlatformToolsLocal.Name, for local resources.
- Cloud: PlatformToolsCloud.Name, for cloud bindings.

Returns the imported module. Call its contract functions module-qualified, because extensions of
one kind export the same function names.

.PARAMETER Kind
Extension kind: Provider, Local or Cloud.

.PARAMETER Name
Stack, local binding or cloud name, as used in product configuration.

.EXAMPLE
$docker = Find-PltfExtension -Kind Local -Name docker
& "$($docker.Name)\Start-LocalResource" @parameters
#>
function Find-PltfExtension {
    [CmdletBinding()]
    [OutputType([Management.Automation.PSModuleInfo])]
    param(
        [Parameter(Mandatory)]
        [ValidateSet('Provider', 'Local', 'Cloud')]
        [String]$Kind,

        [Parameter(Mandatory)]
        [String]$Name
    )

    $key, $property = switch ($Kind) {
        'Provider' { 'PlatformToolsProvider', 'Stack' }
        'Local' { 'PlatformToolsLocal', 'Name' }
        'Cloud' { 'PlatformToolsCloud', 'Name' }
    }
    $matched = @(Get-Module -ListAvailable -Name 'PlatformTools.*' |
            Where-Object { $_.PrivateData -and $_.PrivateData[$key] -and $_.PrivateData[$key][$property] -eq $Name } |
            Group-Object -Property Name |
            ForEach-Object { $_.Group | Sort-Object -Property Version -Descending | Select-Object -First 1 })
    if ($matched.Count -eq 0) {
        $kindName = $Kind.ToLowerInvariant()
        throw "No module handles $kindName '$Name'. Add a module that declares $key.$property = '$Name'."
    }
    if ($matched.Count -gt 1) {
        throw "Several modules handle $($Kind.ToLowerInvariant()) '$Name': $($matched.Name -join ', ')."
    }
    # Global, so the caller's module-qualified calls reach this copy instead of importing another.
    Import-Module -Name $matched[0].Path -Global -PassThru -ErrorAction Stop
}
