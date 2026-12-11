<#
.SYNOPSIS
Checks for a usable AWS session before any lookup.

.DESCRIPTION
Asks STS who the caller is. Without a session it stops with the sign-in command to run, because
signing in needs the person at the keyboard.

.PARAMETER Settings
The product's aws settings: Region and Profile, both optional.

.EXAMPLE
Assert-CloudSession -Settings @{ Profile = 'example-dev'; Region = 'us-west-2' }
#>
function Assert-CloudSession {
    [CmdletBinding()]
    [OutputType([Void])]
    param(
        [Collections.IDictionary]$Settings = @{}
    )

    try {
        $null = Invoke-AwsCli -ArgumentList @('sts', 'get-caller-identity', '--query', 'Account') -Settings $Settings
    }
    catch {
        $signIn = if ($Settings.Profile) { "aws sso login --profile $($Settings.Profile)" } else { 'aws sso login' }
        throw "No AWS session is available. Sign in with '$signIn', then run again."
    }
}
