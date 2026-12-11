BeforeAll {
    Import-Module -Name PlatformTools.Provider.Command -Force
}

Describe 'Get-ProviderRunCommand' {
    It 'splits the Run array into a command and its arguments' {
        $command = Get-ProviderRunCommand -Component @{} -Binding @{ Run = @('npm', 'run', 'start') } -WorkingDirectory $TestDrive

        $command.FilePath | Should -Be 'npm'
        $command.ArgumentList | Should -Be @('run', 'start')
        $command.WorkingDirectory | Should -Be $TestDrive
    }

    It 'requires Run' {
        { Get-ProviderRunCommand -Component @{} -Binding @{} -WorkingDirectory $TestDrive } | Should -Throw '*no Run command*'
    }
}

Describe 'Invoke-ProviderBuild and Invoke-ProviderTest' {
    It 'runs the declared command in the working directory' {
        $output = Invoke-ProviderBuild -Component @{ Build = @('pwsh', '-NoProfile', '-Command', '(Get-Location).Path') } -WorkingDirectory $TestDrive
        $output | Should -Be $TestDrive
    }

    It 'fails when the command fails' {
        { Invoke-ProviderTest -Component @{ Test = @('pwsh', '-NoProfile', '-Command', 'exit 3') } -WorkingDirectory $TestDrive } |
            Should -Throw '*test command failed*'
    }

    It 'requires the command to be declared' {
        { Invoke-ProviderTest -Component @{} -WorkingDirectory $TestDrive } | Should -Throw '*declares no test command*'
    }
}
