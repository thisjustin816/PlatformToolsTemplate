<#
.SYNOPSIS
Runs the AWS CLI with the product's region and profile and returns its trimmed output privately.

.DESCRIPTION
The CLI gets the operating system variables and the AWS variables this process already has, such as
a CI role's credentials, and nothing else. Output is captured, never shown, so a secret value
reaches only the caller.
#>
function Invoke-AwsCli {
    [CmdletBinding()]
    [OutputType([String])]
    param(
        [Parameter(Mandatory)]
        [String[]]$ArgumentList,

        [Collections.IDictionary]$Settings = @{}
    )

    $arguments = [Collections.Generic.List[String]]::new($ArgumentList)
    if ($Settings.Region) { $arguments.AddRange([String[]]@('--region', $Settings.Region)) }
    if ($Settings.Profile) { $arguments.AddRange([String[]]@('--profile', $Settings.Profile)) }
    $arguments.AddRange([String[]]@('--output', 'text'))

    $environment = New-PltfEnvironment -PassThrough @(
        'AWS_PROFILE', 'AWS_REGION', 'AWS_DEFAULT_REGION', 'AWS_CONFIG_FILE', 'AWS_SHARED_CREDENTIALS_FILE',
        'AWS_ACCESS_KEY_ID', 'AWS_SECRET_ACCESS_KEY', 'AWS_SESSION_TOKEN', 'AWS_ROLE_ARN',
        'AWS_WEB_IDENTITY_TOKEN_FILE', 'AWS_CA_BUNDLE', 'HTTPS_PROXY', 'HTTP_PROXY', 'NO_PROXY'
    )
    $output = Invoke-NativeProtocol `
        -FilePath 'aws' `
        -ArgumentList $arguments `
        -WorkingDirectory ([IO.Path]::GetTempPath()) `
        -Environment $environment `
        -InputText ''
    $output.Trim()
}
