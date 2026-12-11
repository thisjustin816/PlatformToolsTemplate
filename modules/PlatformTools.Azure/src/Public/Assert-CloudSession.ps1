<#
.SYNOPSIS
Checks for a usable Azure session before any lookup.

.DESCRIPTION
Asks the Azure CLI for the signed-in account. Without a session it stops with the sign-in command
to run, because signing in needs the person at the keyboard.

.PARAMETER Settings
The product's azure settings: Subscription, KeyVault and AppConfiguration, all optional.

.EXAMPLE
Assert-CloudSession -Settings @{ Subscription = 'example-dev' }
#>
function Assert-CloudSession {
    [CmdletBinding()]
    [OutputType([Void])]
    param(
        [Collections.IDictionary]$Settings = @{}
    )

    try {
        $null = Invoke-AzureCli -ArgumentList @('account', 'show', '--query', 'id') -Settings $Settings
    }
    catch {
        throw "No Azure session is available. Sign in with 'az login', then run again."
    }
}
