Describe 'init.ps1 -Check -AsJson' {
    BeforeAll {
        $script = (Resolve-Path "$PSScriptRoot/../init.ps1").Path
        $config = $env:PLATFORMTOOLS_CONFIG
        $env:PLATFORMTOOLS_CONFIG = $TestDrive
        $products = Join-Path $TestDrive 'products'
        $null = New-Item -ItemType Directory -Path $products, (Join-Path $TestDrive 'web')
        $product = "@{ Repositories = @{ web = @{ Path = '{0}' } }; Components = @{ web = @{ Kind = 'service'; " +
        "Repository = 'web'; Stack = 'command'; Bindings = @{ local = @{ Run = @('pwsh'); Port = 3900 } } } } }"
        Set-Content -LiteralPath (Join-Path $products 'ready.psd1') -Value $product.Replace('{0}', 'web')
        Set-Content -LiteralPath (Join-Path $products 'missing.psd1') -Value $product.Replace('{0}', 'gone')
    }

    AfterAll { $env:PLATFORMTOOLS_CONFIG = $config }

    It 'writes only JSON and exits with <Code> for a product that is <Name>' -ForEach @(
        @{ Name = 'ready'; Code = 0; State = 'Ready' }
        @{ Name = 'missing'; Code = 2; State = 'NeedsAction' }
    ) {
        $output = & pwsh -NoProfile -File $script -Product $Name -Check -AsJson
        $LASTEXITCODE | Should -Be $Code
        ($output | ConvertFrom-Json).State | Should -Be $State
    }

    It 'exits with 1 for an unknown product' {
        $output = & pwsh -NoProfile -File $script -Product unknown -Check -AsJson 2>$null
        $LASTEXITCODE | Should -Be 1
        $output | Should -BeNullOrEmpty
    }
}
