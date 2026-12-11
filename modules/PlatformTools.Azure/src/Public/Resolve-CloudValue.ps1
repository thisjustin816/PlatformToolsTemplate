<#
.SYNOPSIS
Reads a value that infrastructure published to App Configuration or Key Vault.

.DESCRIPTION
A reference with Setting reads that key from the App Configuration store named in Settings, with
the signed-in identity. A reference with Secret reads that secret from the Key Vault named in
Settings. A reference can name its own Store or Vault instead. Failures name the reference and
never include the value or the CLI's output.

.PARAMETER Reference
@{ Setting = 'catalog-url' } or @{ Secret = 'orders-db' }, optionally with Store or Vault.

.PARAMETER Settings
The product's azure settings: Subscription, KeyVault and AppConfiguration.

.EXAMPLE
Resolve-CloudValue -Reference @{ Secret = 'orders-db' } -Settings @{ KeyVault = 'kv-example-dev' }
#>
function Resolve-CloudValue {
    [CmdletBinding()]
    [OutputType([String])]
    param(
        [Parameter(Mandatory)]
        [Collections.IDictionary]$Reference,

        [Collections.IDictionary]$Settings = @{}
    )

    $description, $arguments = if ($Reference.Setting) {
        $store = $Reference.Store ?? $Settings.AppConfiguration
        if (-not $store) { throw 'An Azure Setting reference needs Store or the AppConfiguration setting.' }
        "setting '$($Reference.Setting)' in '$store'"
        , @(
            'appconfig', 'kv', 'show', '--name', $store, '--key', $Reference.Setting,
            '--auth-mode', 'login', '--query', 'value'
        )
    }
    elseif ($Reference.Secret) {
        $vault = $Reference.Vault ?? $Settings.KeyVault
        if (-not $vault) { throw 'An Azure Secret reference needs Vault or the KeyVault setting.' }
        "secret '$($Reference.Secret)' in '$vault'"
        , @('keyvault', 'secret', 'show', '--vault-name', $vault, '--name', $Reference.Secret, '--query', 'value')
    }
    else {
        throw 'An Azure reference needs Setting or Secret.'
    }

    try {
        Invoke-AzureCli -ArgumentList $arguments -Settings $Settings
    }
    catch {
        throw "Reading Azure $description failed. Check that it exists and that this session can read it."
    }
}
