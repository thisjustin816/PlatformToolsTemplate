BeforeAll {
    Import-Module -Name PlatformTools -Force
}

Describe 'Remembered state' {
    BeforeAll {
        $state = $env:PLATFORMTOOLS_STATE
        $env:PLATFORMTOOLS_STATE = Join-Path $TestDrive 'state'
    }

    AfterAll { $env:PLATFORMTOOLS_STATE = $state }

    It 'keeps each product''s choices and the last product' {
        InModuleScope PlatformTools {
            (Get-MenuChoice).LastProduct | Should -BeNullOrEmpty
            Save-MenuChoice -Product shop -Choice @{ ProfileName = 'hybrid' }
            Save-MenuChoice -Product blog -Choice @{ ProfileName = 'local' }
            Save-MenuChoice -Product shop -Choice @{ WorkspaceRoot = '/src/shop' }

            $choice = Get-MenuChoice
            $choice.LastProduct | Should -Be 'shop'
            $choice.Products.shop.ProfileName | Should -Be 'hybrid'
            $choice.Products.shop.WorkspaceRoot | Should -Be '/src/shop'
            $choice.Products.blog.ProfileName | Should -Be 'local'
        }
    }

    It 'treats a damaged menu file as nothing remembered' {
        InModuleScope PlatformTools {
            Set-Content -LiteralPath (Join-Path (Get-StateDirectory) 'menu.json') -Value '{ not json'
            (Get-MenuChoice).Products.Count | Should -Be 0
        }
    }

    It 'reports a run as <Expected> when its host <Case>' -ForEach @(
        @{ Case = 'is alive'; Offset = 0; Expected = 'running' }
        @{ Case = 'has a reused process ID'; Offset = 600000000; Expected = 'exited' }
    ) {
        InModuleScope PlatformTools -Parameters $_ {
            $started = (Get-Process -Id $PID).StartTime.ToUniversalTime().Ticks
            Save-RunRecord -Record @{
                Product     = 'shop'
                State       = 'running'
                HostId      = $PID
                HostStarted = $started - $Offset
            }
            (Get-RunRecord -Product shop).State | Should -Be $Expected
        }
    }

    It 'has no record for a product that never ran' {
        InModuleScope PlatformTools { Get-RunRecord -Product never | Should -BeNullOrEmpty }
    }
}

Describe 'Get-PltfSetupStatus' {
    BeforeAll {
        $products = Join-Path $TestDrive 'products'
        $null = New-Item -ItemType Directory -Path $products, (Join-Path $TestDrive 'web') -Force
        Set-Content -LiteralPath (Join-Path $products 'shop.psd1') -Value @'
@{
    Repositories = @{ web = @{ Path = 'web' } }
    Components   = @{
        web = @{
            Kind       = 'service'
            Repository = 'web'
            Stack      = 'command'
            Bindings   = @{ local = @{ Run = @('pwsh', '-NoProfile'); Port = 3900 } }
        }
    }
}
'@
    }

    It 'is ready when the repositories and programs are present' {
        $status = Get-PltfSetupStatus -Product shop -ConfigRoot $TestDrive
        $status.State | Should -Be 'Ready'
        $status.Requirements.Name | Should -Be 'pwsh'
    }

    It 'names a missing repository and program' {
        $path = Join-Path $products 'shop.psd1'
        $text = Get-Content -LiteralPath $path -Raw
        Set-Content -LiteralPath $path -Value (
            $text -replace "'pwsh'", "'no-such-program'" -replace "Path = 'web'", "Path = 'gone'")
        $status = Get-PltfSetupStatus -Product shop -ConfigRoot $TestDrive -AsJson | ConvertFrom-Json

        $status.State | Should -Be 'NeedsAction'
        $status.Repositories.Status | Should -Be 'Missing'
        $status.Requirements.State | Should -Be 'Missing'
        $status.Requirements.Message | Should -Match 'no-such-program'
    }
}
