BeforeAll {
    Import-Module -Name PlatformTools.Local.Docker -Force
}

Describe 'Start-LocalResource' {
    It 'publishes on loopback, passes values by name only, and returns expanded Provides' {
        InModuleScope PlatformTools.Local.Docker {
            $script:calls = [Collections.Generic.List[Object]]::new()
            Mock Invoke-Docker {
                $script:calls.Add([PSCustomObject]@{ Arguments = $ArgumentList; Environment = $Environment })
                switch ($ArgumentList[0]) {
                    'ps' { @() }
                    'port' { '127.0.0.1:49200'; '[::1]:49200' }
                    default { 'container-id' }
                }
            }
            $binding = @{
                Image       = 'postgres:16-alpine'
                Port        = 5432
                Environment = @{ POSTGRES_PASSWORD = 'local-only' }
                Ready       = @('pg_isready')
                Provides    = @{ DATABASE_URL = 'postgres://{host}:{port}/orders' }
            }

            $values = Start-LocalResource -Product shop -Component ordersDb -Binding $binding

            $values.DATABASE_URL | Should -Be 'postgres://127.0.0.1:49200/orders'
            $run = $script:calls | Where-Object { $_.Arguments[0] -eq 'run' }
            $run.Arguments | Should -Contain '127.0.0.1::5432'
            $run.Arguments | Should -Contain 'POSTGRES_PASSWORD'
            $run.Arguments | Should -Not -Contain 'local-only'
            $run.Environment.POSTGRES_PASSWORD | Should -Be 'local-only'
            $run.Arguments | Should -Contain 'platformtools.product=shop'
            ($script:calls | Where-Object { $_.Arguments[0] -eq 'exec' }).Arguments | Should -Be @('exec', 'platformtools-shop-ordersdb', 'pg_isready')
        }
    }

    It 'reuses a running container' {
        InModuleScope PlatformTools.Local.Docker {
            Mock Invoke-Docker {
                switch ($ArgumentList[0]) {
                    'ps' { 'running' }
                    'port' { '127.0.0.1:49201' }
                    default { '' }
                }
            }
            $null = Start-LocalResource -Product shop -Component cache -Binding @{ Image = 'redis'; Port = 6379; Ready = @('true') }
            Should -Invoke Invoke-Docker -ParameterFilter { $ArgumentList[0] -eq 'run' } -Times 0 -Exactly
        }
    }
}

Describe 'Get-LocalResourceStatus and Stop-LocalResource' {
    BeforeAll {
        InModuleScope PlatformTools.Local.Docker {
            Mock Invoke-Docker {
                if ($ArgumentList[0] -eq 'ps') {
                    '{"Names":"platformtools-shop-cache","State":"running","Ports":"127.0.0.1:49201->6379/tcp","Labels":"platformtools.component=cache,platformtools.product=shop"}'
                    '{"Names":"platformtools-shop-db","State":"exited","Ports":"","Labels":"platformtools.product=shop,platformtools.component=db"}'
                }
            }
        }
    }

    It 'lists the product containers with their components' {
        $status = @(Get-LocalResourceStatus -Product shop)

        $status.Component | Should -Be @('cache', 'db')
        $status.State | Should -Be @('running', 'exited')
    }

    It 'removes only the requested components' {
        Stop-LocalResource -Product shop -Component db -Confirm:$false
        Should -Invoke Invoke-Docker -ModuleName PlatformTools.Local.Docker -ParameterFilter { $ArgumentList[0] -eq 'rm' } -Times 1 -Exactly
        Should -Invoke Invoke-Docker -ModuleName PlatformTools.Local.Docker -ParameterFilter { $ArgumentList[-1] -eq 'platformtools-shop-db' } -Times 1 -Exactly
    }
}
