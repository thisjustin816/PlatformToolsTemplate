<#
.SYNOPSIS
Waits until a started service accepts connections on its loopback port.
#>
function Wait-ServicePort {
    [CmdletBinding()]
    [OutputType([Void])]
    param(
        [Parameter(Mandatory)]
        [Collections.IDictionary]$Service,

        [Parameter(Mandatory)]
        [Int32]$Port,

        [Threading.CancellationToken]$CancellationToken = [Threading.CancellationToken]::None,

        [Int32]$TimeoutSeconds = 60
    )

    $deadline = [DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
    while ([DateTime]::UtcNow -lt $deadline) {
        $CancellationToken.ThrowIfCancellationRequested()
        Write-ServiceOutput -Service $Service
        if ($Service.Job.State -in @('Completed', 'Failed', 'Stopped')) {
            throw "Service '$($Service.Name)' exited before it listened on port $Port."
        }
        $client = [Net.Sockets.TcpClient]::new()
        try {
            if ($client.ConnectAsync('127.0.0.1', $Port).Wait(500)) { return }
        }
        catch {
            Start-Sleep -Milliseconds 250
        }
        finally {
            $client.Dispose()
        }
    }
    throw "Service '$($Service.Name)' did not listen on port $Port within $TimeoutSeconds seconds."
}
