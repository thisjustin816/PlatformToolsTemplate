Describe 'Start-PltfProduct -Background' -Tag 'EndToEnd' {
    BeforeAll {
        Import-Module -Name PlatformTools -Force
        $state = $env:PLATFORMTOOLS_STATE
        $env:PLATFORMTOOLS_STATE = Join-Path $TestDrive 'state'
        $probe = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback, 0)
        $probe.Start()
        $port = $probe.LocalEndpoint.Port
        $probe.Stop()
        $url = "http://127.0.0.1:$port/"

        $null = New-Item -ItemType Directory -Path (Join-Path $TestDrive 'products'), (Join-Path $TestDrive 'web')
        Set-Content -LiteralPath (Join-Path $TestDrive 'web' 'serve.ps1') -Value @"
`$listener = [Net.HttpListener]::new()
`$listener.Prefixes.Add('$url')
`$listener.Start()
[Console]::WriteLine('web is listening')
while (`$true) {
    `$context = `$listener.GetContext()
    `$context.Response.Close([Text.Encoding]::UTF8.GetBytes('hello'), `$true)
}
"@
        Set-Content -LiteralPath (Join-Path $TestDrive 'products' 'shop.psd1') -Value @"
@{
    Repositories = @{ web = @{ Path = 'web' } }
    Components   = @{
        web = @{
            Kind       = 'service'
            Repository = 'web'
            Stack      = 'command'
            Bindings   = @{ local = @{ Run = @('pwsh', '-NoProfile', '-File', 'serve.ps1'); Port = $port } }
        }
    }
}
"@
        # Another process starts the run, so this one shows that it outlives its starter.
        $starter = Join-Path $TestDrive 'start.ps1'
        $output = Join-Path $TestDrive 'start.log'
        Set-Content -LiteralPath $starter -Value @"
`$env:PSModulePath = '$env:PSModulePath'
`$env:PLATFORMTOOLS_STATE = '$env:PLATFORMTOOLS_STATE'
try {
    Import-Module -Name PlatformTools
    Start-PltfProduct -Product shop -ConfigRoot '$TestDrive' -Background -Confirm:`$false *> '$output'
}
catch { `$_ | Out-String | Add-Content -LiteralPath '$output' }
"@
        $program = [Environment]::ProcessPath
        if ($IsWindows) {
            # CI runners hold their processes in a job that nothing can leave. WMI starts one outside it.
            $commandLine = "`"$program`" -NoProfile -File `"$starter`""
            $process = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{
                CommandLine = $commandLine
            }
            Wait-Process -Id $process.ProcessId -Timeout 90 -ErrorAction Ignore
        }
        else { & $program -NoProfile -File $starter }
        $run = Get-PltfProductStatus -Product shop -ConfigRoot $TestDrive
        if (-not $run) { throw "The background run did not start. $(Get-Content -LiteralPath $output -Raw)" }
    }

    AfterAll {
        Stop-PltfProduct -Product shop -ConfigRoot $TestDrive -Confirm:$false
        $env:PLATFORMTOOLS_STATE = $state
    }

    It 'keeps the service running after the starting process has ended' {
        Invoke-RestMethod -Uri $url -TimeoutSec 10 | Should -Be 'hello'
        $status = Get-PltfProductStatus -Product shop -ConfigRoot $TestDrive
        ($status | Where-Object Component -EQ 'web').State | Should -Be 'running'
    }

    It 'keeps the service log' {
        Get-PltfLog -Product shop -Component web | Should -Contain 'web is listening'
    }

    It 'refuses a second background run' {
        { Start-PltfProduct -Product shop -ConfigRoot $TestDrive -Background -Confirm:$false } |
            Should -Throw '*already running*'
    }

    It 'stops the service from another process' {
        Stop-PltfProduct -Product shop -ConfigRoot $TestDrive -Confirm:$false
        Get-PltfProductStatus -Product shop -ConfigRoot $TestDrive | Should -BeNullOrEmpty
        { Invoke-RestMethod -Uri $url -TimeoutSec 2 } | Should -Throw
    }
}
