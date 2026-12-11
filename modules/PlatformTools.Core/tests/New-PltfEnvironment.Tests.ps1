BeforeAll {
    Import-Module -Name PlatformTools.Core -Force
}

Describe 'New-PltfEnvironment' {
    BeforeEach {
        $env:PLTF_TEST_SECRET = 'should-not-pass'
        $env:PLTF_TEST_ALLOWED = 'allowed'
    }

    AfterEach {
        Remove-Item -Path Env:PLTF_TEST_SECRET, Env:PLTF_TEST_ALLOWED -ErrorAction Ignore
    }

    It 'keeps PATH and drops variables that are not allowed' {
        $environment = New-PltfEnvironment

        $environment.PATH | Should -Be $env:PATH
        $environment.ContainsKey('PLTF_TEST_SECRET') | Should -BeFalse
    }

    It 'copies PassThrough names and applies values' {
        $environment = New-PltfEnvironment -PassThrough 'PLTF_TEST_ALLOWED' -Values @{ PORT = 3101 }

        $environment.PLTF_TEST_ALLOWED | Should -Be 'allowed'
        $environment.PORT | Should -Be '3101'
    }

    It 'removes a variable whose value is null' {
        (New-PltfEnvironment -Values @{ PATH = $null }).ContainsKey('PATH') | Should -BeFalse
    }

    It 'matches names without regard to case' {
        (New-PltfEnvironment -Values @{ port = '1' }).PORT | Should -Be '1'
    }
}
