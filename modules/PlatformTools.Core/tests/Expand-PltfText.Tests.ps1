BeforeAll {
    Import-Module -Name PlatformTools.Core -Force
}

Describe 'Expand-PltfText' {
    It 'expands placeholders in a string' {
        Expand-PltfText -InputObject '/{environment}/orders/{port}' -Values @{ environment = 'dev'; port = 5432 } |
            Should -Be '/dev/orders/5432'
    }

    It 'expands nested hashtables and arrays' {
        $result = Expand-PltfText -InputObject @{ Secret = '{environment}/db'; Tags = @('{environment}', 'fixed') } -Values @{ environment = 'qa' }

        $result.Secret | Should -Be 'qa/db'
        $result.Tags | Should -Be @('qa', 'fixed')
    }

    It 'keeps a one-element array an array' {
        $result = Expand-PltfText -InputObject @('{environment}') -Values @{ environment = 'qa' }
        , $result | Should -BeOfType [Object[]]
    }

    It 'leaves values without placeholders alone' {
        Expand-PltfText -InputObject 3101 -Values @{} | Should -Be 3101
        Expand-PltfText -InputObject $null -Values @{} | Should -BeNullOrEmpty
    }

    It 'fails on an unknown placeholder' {
        { Expand-PltfText -InputObject '{enviroment}' -Values @{ environment = 'dev' } } | Should -Throw "*'{enviroment}' has no value*"
    }
}
