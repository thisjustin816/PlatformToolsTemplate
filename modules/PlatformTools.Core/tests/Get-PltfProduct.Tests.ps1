BeforeAll {
    Import-Module -Name PlatformTools.Core -Force

    function New-TestProduct {
        param([String]$Name = 'shop', [String]$Content)
        $products = Join-Path $TestDrive 'products'
        $null = New-Item -ItemType Directory -Path $products -Force
        Set-Content -LiteralPath (Join-Path $products "$Name.psd1") -Value $Content
    }
}

Describe 'Get-PltfProduct' {
    It 'loads the example product from the repository configuration' {
        $product = Get-PltfProduct -Name example

        $product.PSTypeNames | Should -Contain 'PlatformTools.Product'
        $product.Components.Keys | Sort-Object | Should -Be @('catalog', 'orders', 'ordersDb')
        $product.ConfigRoot | Should -Be (Join-Path (Resolve-Path "$PSScriptRoot/../../..").Path 'config')
    }

    It 'reads the configuration directory from PLATFORMTOOLS_CONFIG' {
        New-TestProduct -Content "@{ Components = @{ cache = @{ Kind = 'resource'; Bindings = @{ local = @{ Using = 'docker' } } } } }"
        $saved = $env:PLATFORMTOOLS_CONFIG
        try {
            $env:PLATFORMTOOLS_CONFIG = $TestDrive
            (Get-PltfProduct -Name shop).ConfigRoot | Should -Be $TestDrive
        }
        finally {
            $env:PLATFORMTOOLS_CONFIG = $saved
        }
    }

    It 'rejects a name that could leave the products directory' {
        { Get-PltfProduct -Name '../secrets' -ConfigRoot $TestDrive } | Should -Throw
    }

    It 'reports a missing product' {
        { Get-PltfProduct -Name missing -ConfigRoot $TestDrive } | Should -Throw "*has no configuration*"
    }

    It 'reports every configuration problem at once' {
        New-TestProduct -Content @'
@{
    Repositories = @{ web = @{ Url = 'https://example.test/web.git'; Path = '../web' } }
    Components   = @{
        web   = @{ Kind = 'service'; Repository = 'api'; DependsOn = @('queue'); Bindings = @{ local = @{}; cloud = @{} } }
        cache = @{ Kind = 'resource'; Bindings = @{ remote = @{ Using = 'docker' } } }
        odd   = @{ Kind = 'job'; Bindings = @{ local = @{ Using = 'docker' } } }
    }
    Profiles     = @{ dev = @{ Default = 'hybrid'; Local = @('ghost') } }
}
'@
        $failure = { Get-PltfProduct -Name shop -ConfigRoot $TestDrive } | Should -Throw -PassThru
        $message = $failure.Exception.Message

        $message | Should -BeLike "*Repository 'web' needs exactly one of Url or Path.*"
        $message | Should -BeLike "*Component 'web' needs a Stack.*"
        $message | Should -BeLike "*names repository 'api', which is not defined.*"
        $message | Should -BeLike "*depends on 'queue', which is not defined.*"
        $message | Should -BeLike "*Component 'web' needs Run in its local binding.*"
        $message | Should -BeLike "*Component 'web' needs Using in its cloud binding.*"
        $message | Should -BeLike "*has binding 'remote'*"
        $message | Should -BeLike "*Component 'odd' needs Kind*"
        $message | Should -BeLike "*Profile 'dev' needs Default*"
        $message | Should -BeLike "*names component 'ghost'*"
    }

    It 'requires at least one component' {
        New-TestProduct -Content '@{ Components = @{} }'
        { Get-PltfProduct -Name shop -ConfigRoot $TestDrive } | Should -Throw '*defines no components*'
    }
}
