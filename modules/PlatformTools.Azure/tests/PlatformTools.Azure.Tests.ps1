BeforeAll {
    Import-Module -Name PlatformTools.Azure -Force
}

Describe 'Resolve-CloudValue' {
    It 'reads an App Configuration setting from the configured store' {
        InModuleScope PlatformTools.Azure {
            Mock Invoke-NativeProtocol { "https://catalog.example.test`n" }

            Resolve-CloudValue -Reference @{ Setting = 'catalog-url' } -Settings @{ AppConfiguration = 'appcs-dev'; Subscription = 'sub' } |
                Should -Be 'https://catalog.example.test'
            Should -Invoke Invoke-NativeProtocol -Times 1 -Exactly -ParameterFilter {
                $FilePath -eq 'az' -and
                ($ArgumentList -join ' ') -eq 'appconfig kv show --name appcs-dev --key catalog-url --auth-mode login --query value --subscription sub --output tsv --only-show-errors'
            }
        }
    }

    It 'reads a Key Vault secret, preferring the reference vault' {
        InModuleScope PlatformTools.Azure {
            Mock Invoke-NativeProtocol { 'secret' }
            Resolve-CloudValue -Reference @{ Secret = 'db'; Vault = 'kv-other' } -Settings @{ KeyVault = 'kv-dev' } | Should -Be 'secret'
            Should -Invoke Invoke-NativeProtocol -ParameterFilter { $ArgumentList -contains 'kv-other' -and $ArgumentList -notcontains 'kv-dev' }
        }
    }

    It 'requires a store or vault' {
        { Resolve-CloudValue -Reference @{ Setting = 'x' } } | Should -Throw '*AppConfiguration*'
        { Resolve-CloudValue -Reference @{ Secret = 'x' } } | Should -Throw '*KeyVault*'
    }

    It 'names the reference but not the CLI output on failure' {
        InModuleScope PlatformTools.Azure {
            Mock Invoke-NativeProtocol { throw 'raw output with sensitive detail' }
            $failure = { Resolve-CloudValue -Reference @{ Secret = 'db' } -Settings @{ KeyVault = 'kv' } } | Should -Throw -PassThru
            $failure.Exception.Message | Should -BeLike "*secret 'db' in 'kv'*"
            $failure.Exception.Message | Should -Not -BeLike '*sensitive*'
        }
    }
}

Describe 'Assert-CloudSession' {
    It 'tells the user how to sign in when there is no session' {
        InModuleScope PlatformTools.Azure {
            Mock Invoke-NativeProtocol { throw 'expired' }
            { Assert-CloudSession } | Should -Throw "*az login*"
        }
    }
}
