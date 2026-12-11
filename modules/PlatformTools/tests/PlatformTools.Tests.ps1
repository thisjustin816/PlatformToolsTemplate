BeforeAll {
    Import-Module -Name PlatformTools -Force
    $repositoryRoot = (Resolve-Path "$PSScriptRoot/../../..").Path
}

Describe 'Initialize-PltfWorkspace' {
    It 'reports present Path repositories and would clone missing Url repositories' {
        $products = Join-Path $TestDrive 'products'
        $null = New-Item -ItemType Directory -Path $products, (Join-Path $TestDrive 'local') -Force
        Set-Content -LiteralPath (Join-Path $products 'shop.psd1') -Value @'
@{
    Repositories = @{
        local  = @{ Path = 'local' }
        remote = @{ Url = 'https://example.test/remote.git' }
    }
    Components   = @{ cache = @{ Kind = 'resource'; Bindings = @{ local = @{ Using = 'docker' } } } }
}
'@
        $workspace = Join-Path $TestDrive 'workspace'
        $result = @(Initialize-PltfWorkspace -Product shop -ConfigRoot $TestDrive -WorkspaceRoot $workspace -WhatIf)

        ($result | Where-Object Repository -EQ 'local').Status | Should -Be 'Present'
        ($result | Where-Object Repository -EQ 'remote').Status | Should -Be 'WouldClone'
        ($result | Where-Object Repository -EQ 'remote').Directory | Should -Be (Join-Path $workspace 'remote')
        Test-Path -LiteralPath $workspace | Should -BeFalse
    }
}

Describe 'Invoke-PltfBuild and Invoke-PltfTest' {
    It 'runs each service command and returns one result per service' {
        $results = @(Invoke-PltfBuild -Product example 6>$null)

        $results.Component | Should -Be @('catalog', 'orders')
        $results.Action | Sort-Object -Unique | Should -Be 'Build'
    }

    It 'rejects a component that is not a service' {
        { Invoke-PltfTest -Product example -Component ordersDb } | Should -Throw "*'ordersDb' is not a service*"
    }
}

Describe 'Start-PltfProduct' {
    It 'returns the plan without starting anything under WhatIf' {
        $plan = @(Start-PltfProduct -Product example -ProfileName hybrid -WhatIf)
        $plan.Component | Should -Be @('catalog', 'ordersDb', 'orders')
    }

    It 'returns the plan as JSON' {
        $json = Start-PltfProduct -Product example -WhatIf -AsJson | ConvertFrom-Json
        $json.Count | Should -Be 3
    }
}

Describe 'Resolve-ComponentDirectory' {
    It 'resolves Path repositories against the configuration directory' {
        InModuleScope PlatformTools -Parameters @{ Root = $repositoryRoot } {
            $product = Get-PltfProduct -Name example
            Resolve-ComponentDirectory -Product $product -Component orders |
                Should -Be (Join-Path $Root 'examples' 'orders')
        }
    }

    It 'expands ~ in the workspace root' {
        InModuleScope PlatformTools {
            $product = [PSCustomObject]@{ PSTypeName = 'PlatformTools.Product'; Name = 'shop'; Workspace = '~/src/shop' }
            Resolve-ComponentDirectory -Product $product |
                Should -Be (Join-Path ([Environment]::GetFolderPath('UserProfile')) 'src' 'shop')
        }
    }
}
