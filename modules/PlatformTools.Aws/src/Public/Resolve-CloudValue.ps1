<#
.SYNOPSIS
Reads a value that infrastructure published to Parameter Store or Secrets Manager.

.DESCRIPTION
A reference with Parameter reads that Parameter Store name, decrypting a SecureString. A reference
with Secret reads that Secrets Manager secret's string value. Failures name the reference and never
include the value or the CLI's output.

.PARAMETER Reference
@{ Parameter = '/dev/orders/url' } or @{ Secret = 'dev/orders/database-url' }.

.PARAMETER Settings
The product's aws settings: Region and Profile, both optional.

.EXAMPLE
Resolve-CloudValue -Reference @{ Parameter = '/dev/orders/url' } -Settings @{ Region = 'us-west-2' }
#>
function Resolve-CloudValue {
    [CmdletBinding()]
    [OutputType([String])]
    param(
        [Parameter(Mandatory)]
        [Collections.IDictionary]$Reference,

        [Collections.IDictionary]$Settings = @{}
    )

    $description, $arguments = if ($Reference.Parameter) {
        "parameter '$($Reference.Parameter)'"
        , @('ssm', 'get-parameter', '--name', $Reference.Parameter, '--with-decryption', '--query', 'Parameter.Value')
    }
    elseif ($Reference.Secret) {
        "secret '$($Reference.Secret)'"
        , @('secretsmanager', 'get-secret-value', '--secret-id', $Reference.Secret, '--query', 'SecretString')
    }
    else {
        throw 'An AWS reference needs Parameter or Secret.'
    }

    try {
        Invoke-AwsCli -ArgumentList $arguments -Settings $Settings
    }
    catch {
        throw "Reading AWS $description failed. Check that it exists and that this session can read it."
    }
}
