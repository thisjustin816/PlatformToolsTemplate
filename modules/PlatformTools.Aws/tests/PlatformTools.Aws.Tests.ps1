BeforeAll {
    Import-Module -Name PlatformTools.Aws -Force
}

Describe 'Resolve-CloudValue' {
    It 'reads a parameter with decryption, region and profile' {
        InModuleScope PlatformTools.Aws {
            Mock Invoke-NativeProtocol { "value`n" }

            Resolve-CloudValue -Reference @{ Parameter = '/dev/orders/url' } -Settings @{ Region = 'us-west-2'; Profile = 'dev' } |
                Should -Be 'value'
            Should -Invoke Invoke-NativeProtocol -Times 1 -Exactly -ParameterFilter {
                $FilePath -eq 'aws' -and
                ($ArgumentList -join ' ') -eq 'ssm get-parameter --name /dev/orders/url --with-decryption --query Parameter.Value --region us-west-2 --profile dev --output text'
            }
        }
    }

    It 'reads a secret string' {
        InModuleScope PlatformTools.Aws {
            Mock Invoke-NativeProtocol { 'secret' }
            Resolve-CloudValue -Reference @{ Secret = 'dev/orders/db' } | Should -Be 'secret'
            Should -Invoke Invoke-NativeProtocol -ParameterFilter { $ArgumentList[0] -eq 'secretsmanager' }
        }
    }

    It 'names the reference but not the CLI output on failure' {
        InModuleScope PlatformTools.Aws {
            Mock Invoke-NativeProtocol { throw 'raw output with sensitive detail' }
            $failure = { Resolve-CloudValue -Reference @{ Parameter = '/dev/x' } } | Should -Throw -PassThru
            $failure.Exception.Message | Should -BeLike "*parameter '/dev/x'*"
            $failure.Exception.Message | Should -Not -BeLike '*sensitive*'
        }
    }

    It 'requires Parameter or Secret' {
        { Resolve-CloudValue -Reference @{ Name = 'x' } } | Should -Throw '*Parameter or Secret*'
    }
}

Describe 'Assert-CloudSession' {
    It 'tells the user how to sign in when there is no session' {
        InModuleScope PlatformTools.Aws {
            Mock Invoke-NativeProtocol { throw 'expired' }
            { Assert-CloudSession -Settings @{ Profile = 'dev' } } | Should -Throw "*aws sso login --profile dev*"
        }
    }
}
