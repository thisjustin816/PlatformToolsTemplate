BeforeAll {
    Import-Module -Name PlatformTools.Core -Force
    $product = Get-PltfProduct -Name example

    function Get-Mode {
        param([Object[]]$Plan)
        $modes = [ordered]@{}
        foreach ($step in $Plan) { $modes[$step.Component] = $step.Mode }
        $modes
    }
}

Describe 'Get-PltfRunPlan' {
    It 'runs everything locally, dependencies first, by default' {
        $plan = @($product | Get-PltfRunPlan)

        $plan.Component | Should -Be @('catalog', 'ordersDb', 'orders')
        $plan.Mode | Should -Be @('local', 'local', 'local')
        $plan[1].Using | Should -Be 'docker'
        $plan[0].Using | Should -Be 'command'
        @($plan.Environment | Where-Object { $_ }) | Should -BeNullOrEmpty
    }

    It 'follows the profile default and its local list' {
        $plan = @($product | Get-PltfRunPlan -ProfileName hybrid)
        $modes = Get-Mode $plan

        $modes.orders | Should -Be 'local'
        $modes.catalog | Should -Be 'cloud'
        $modes.ordersDb | Should -Be 'cloud'
        ($plan | Where-Object Component -EQ 'catalog').Environment | Should -Be 'dev'
        ($plan | Where-Object Component -EQ 'ordersDb').Using | Should -Be 'aws'
    }

    It 'lets Local and Cloud override the profile' {
        $modes = Get-Mode @($product | Get-PltfRunPlan -ProfileName hybrid -Local catalog -Cloud orders)

        $modes.catalog | Should -Be 'local'
        $modes.orders | Should -Be 'cloud'
    }

    It 'lets Environment override the profile environment' {
        $plan = @($product | Get-PltfRunPlan -ProfileName hybrid -Environment staging)
        ($plan | Where-Object Mode -EQ 'cloud').Environment | Sort-Object -Unique | Should -Be 'staging'
    }

    It 'includes only the requested components and their dependencies' {
        (@($product | Get-PltfRunPlan -Component catalog)).Component | Should -Be @('catalog')
        (@($product | Get-PltfRunPlan -Component orders)).Component | Should -Be @('catalog', 'ordersDb', 'orders')
    }

    It 'needs an environment for a cloud binding' {
        { $product | Get-PltfRunPlan -Cloud catalog } | Should -Throw '*needs an Environment*'
    }

    It 'rejects an unknown profile, unknown component and a conflicting request' {
        { $product | Get-PltfRunPlan -ProfileName missing } | Should -Throw "*no profile 'missing'*"
        { $product | Get-PltfRunPlan -Local ghost } | Should -Throw "*'ghost' is not defined*"
        { $product | Get-PltfRunPlan -Local orders -Cloud orders -Environment dev } | Should -Throw '*both local and cloud*'
    }

    It 'rejects a dependency cycle' {
        $cyclic = [PSCustomObject]@{
            PSTypeName = 'PlatformTools.Product'
            Name       = 'cyclic'
            Components = @{
                a = @{ Kind = 'resource'; DependsOn = @('b'); Bindings = @{ local = @{ Using = 'docker' } } }
                b = @{ Kind = 'resource'; DependsOn = @('a'); Bindings = @{ local = @{ Using = 'docker' } } }
            }
            Profiles   = @{}
        }
        { $cyclic | Get-PltfRunPlan } | Should -Throw '*cycle*'
    }
}
