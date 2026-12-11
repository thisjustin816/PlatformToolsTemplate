<#
.SYNOPSIS
Runs the Azure CLI in the product's subscription and returns its trimmed output privately.

.DESCRIPTION
The CLI gets the operating system variables and the Azure variables this process already has, such
as a CI identity's settings, and nothing else. Output is captured, never shown, so a secret value
reaches only the caller.
#>
function Invoke-AzureCli {
    [CmdletBinding()]
    [OutputType([String])]
    param(
        [Parameter(Mandatory)]
        [String[]]$ArgumentList,

        [Collections.IDictionary]$Settings = @{}
    )

    $arguments = [Collections.Generic.List[String]]::new($ArgumentList)
    if ($Settings.Subscription) { $arguments.AddRange([String[]]@('--subscription', $Settings.Subscription)) }
    $arguments.AddRange([String[]]@('--output', 'tsv', '--only-show-errors'))

    $environment = New-PltfEnvironment -PassThrough @(
        'AZURE_CONFIG_DIR', 'AZURE_CLIENT_ID', 'AZURE_TENANT_ID', 'AZURE_FEDERATED_TOKEN_FILE',
        'AZURE_CORE_COLLECT_TELEMETRY', 'REQUESTS_CA_BUNDLE', 'HTTPS_PROXY', 'HTTP_PROXY', 'NO_PROXY'
    )
    $output = Invoke-NativeProtocol `
        -FilePath 'az' `
        -ArgumentList $arguments `
        -WorkingDirectory ([IO.Path]::GetTempPath()) `
        -Environment $environment `
        -InputText ''
    $output.Trim()
}
