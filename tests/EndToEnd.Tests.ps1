BeforeDiscovery {
    # The example database is a Linux image, so Docker in Windows-container mode cannot run it.
    $dockerReady = [Boolean](Get-Command -Name docker -ErrorAction Ignore)
    if ($dockerReady) {
        $osType = & docker info --format '{{.OSType}}' 2>$null
        $dockerReady = $LASTEXITCODE -eq 0 -and $osType -eq 'linux'
    }
}

Describe 'Start-PltfProduct with the example product' -Tag 'EndToEnd' -Skip:(-not $dockerReady) {
    BeforeAll {
        Import-Module -Name PlatformTools -Force
        $cancellation = [Threading.CancellationTokenSource]::new()
        $run = Start-ThreadJob -ScriptBlock {
            param($Token)
            Import-Module -Name PlatformTools
            Start-PltfProduct -Product example -CancellationToken $Token -Confirm:$false
        } -ArgumentList $cancellation.Token

        $response = $null
        $deadline = [DateTime]::UtcNow.AddMinutes(3)
        while (-not $response -and [DateTime]::UtcNow -lt $deadline -and $run.State -in @('NotStarted', 'Running')) {
            try { $response = Invoke-RestMethod -Uri 'http://127.0.0.1:3101/' -TimeoutSec 2 }
            catch { Start-Sleep -Seconds 1 }
        }
    }

    AfterAll {
        $cancellation.Cancel()
        $null = Wait-Job -Job $run -Timeout 60
        Remove-Job -Job $run -Force
        $cancellation.Dispose()
        Stop-PltfProduct -Product example -Confirm:$false
    }

    It 'starts orders with the database and catalog it depends on' {
        $response | Should -Not -BeNullOrEmpty -Because (Receive-Job -Job $run -Keep *>&1 | Out-String)
        $response.Service | Should -Be 'orders'
        $response.HasDatabase | Should -BeTrue
        $response.CatalogUrl | Should -Be 'http://127.0.0.1:3102/'
    }

    It 'reports the database container while running' {
        (Get-PltfProductStatus -Product example).Component | Should -Contain 'ordersDb'
    }

    It 'stops services and removes the container when cancelled' {
        $cancellation.Cancel()
        $null = Wait-Job -Job $run -Timeout 60
        $run.State | Should -Not -Be 'Running'
        Get-PltfProductStatus -Product example | Should -BeNullOrEmpty
        $client = [Net.Sockets.TcpClient]::new()
        try { $client.ConnectAsync('127.0.0.1', 3101).Wait(1000) | Should -BeFalse }
        catch { $_ | Should -Not -BeNullOrEmpty }
        finally { $client.Dispose() }
    }
}
