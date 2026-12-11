<#
.SYNOPSIS
Starts a resource container and returns the values it provides.

.DESCRIPTION
Runs Binding.Image with its container Port published on a free loopback port, passing
Binding.Environment through the Docker CLI's environment rather than its arguments. Waits until
the Binding.Ready command succeeds inside the container, or until the port accepts connections.
Returns Binding.Provides with {host} and {port} expanded to the published address. A running
container from an earlier run with -KeepResources is reused.

.PARAMETER Product
Product name, recorded on the container as a label.

.PARAMETER Component
Component name, recorded on the container as a label.

.PARAMETER Binding
Local binding: Image, Port, and optionally Environment, Ready, Command and Provides.

.PARAMETER TimeoutSeconds
How long to wait for the resource to become ready.

.EXAMPLE
Start-LocalResource -Product example -Component ordersDb -Binding $binding
#>
function Start-LocalResource {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Start-PltfProduct confirms the run that calls this contract function.'
    )]
    [CmdletBinding()]
    [OutputType([Collections.Hashtable])]
    param(
        [Parameter(Mandatory)]
        [String]$Product,

        [Parameter(Mandatory)]
        [String]$Component,

        [Parameter(Mandatory)]
        [Collections.IDictionary]$Binding,

        [Int32]$TimeoutSeconds = 60
    )

    if (-not $Binding.Image -or -not $Binding.Port) {
        throw "Component '$Component' needs Image and Port in its docker binding."
    }
    $name = Get-ContainerName -Product $Product -Component $Component
    $existing = @(Invoke-Docker -ArgumentList @('ps', '--all', '--filter', "name=^/$name$", '--format', '{{.State}}'))
    if ($existing -and $existing[0] -ne 'running') {
        $null = Invoke-Docker -ArgumentList @('rm', '--force', $name) `
            -FailureMessage "Removing stopped container '$name' failed."
    }
    if (-not $existing -or $existing[0] -ne 'running') {
        $arguments = [Collections.Generic.List[String]]::new()
        $arguments.AddRange([String[]]@(
                'run', '--detach', '--quiet', '--name', $name,
                '--label', "platformtools.product=$Product", '--label', "platformtools.component=$Component",
                '--publish', "127.0.0.1::$($Binding.Port)"
            ))
        foreach ($variable in @(($Binding.Environment ?? @{}).Keys)) {
            $arguments.AddRange([String[]]@('--env', $variable))
        }
        $arguments.Add([String]$Binding.Image)
        foreach ($argument in @($Binding.Command)) { if ($argument) { $arguments.Add([String]$argument) } }
        $null = Invoke-Docker -ArgumentList $arguments -Environment $Binding.Environment `
            -FailureMessage "Starting container '$name' failed."
    }

    $address = @(Invoke-Docker -ArgumentList @('port', $name, "$($Binding.Port)/tcp")) |
        Where-Object { $_ -match '^127\.0\.0\.1:\d+$' } |
        Select-Object -First 1
    if (-not $address) { throw "Container '$name' has no loopback port for $($Binding.Port)." }
    $hostPort = [Int32]($address -split ':')[-1]

    $deadline = [DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
    while ($true) {
        $ready = try {
            if ($Binding.Ready) {
                $readyCommand = @($Binding.Ready | ForEach-Object { [String]$_ })
                $null = Invoke-Docker -ArgumentList (@('exec', $name) + $readyCommand)
                $true
            }
            else {
                $client = [Net.Sockets.TcpClient]::new()
                try { $client.ConnectAsync('127.0.0.1', $hostPort).Wait(500) } finally { $client.Dispose() }
            }
        }
        catch { $false }
        if ($ready) { break }
        if ([DateTime]::UtcNow -ge $deadline) {
            throw "Container '$name' was not ready within $TimeoutSeconds seconds."
        }
        Start-Sleep -Milliseconds 500
    }

    $values = @{}
    $placeholders = @{ host = '127.0.0.1'; port = $hostPort }
    $expanded = Expand-PltfText -InputObject ($Binding.Provides ?? @{}) -Values $placeholders
    foreach ($entry in $expanded.GetEnumerator()) { $values[$entry.Key] = $entry.Value }
    $values
}
