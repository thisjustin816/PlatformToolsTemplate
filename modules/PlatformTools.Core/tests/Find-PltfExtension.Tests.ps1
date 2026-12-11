BeforeAll {
    Import-Module -Name PlatformTools.Core -Force
}

Describe 'Find-PltfExtension' {
    It 'finds the built extension that declares the name' {
        (Find-PltfExtension -Kind Provider -Name command).Name | Should -Be 'PlatformTools.Provider.Command'
        (Find-PltfExtension -Kind Local -Name docker).Name | Should -Be 'PlatformTools.Local.Docker'
        (Find-PltfExtension -Kind Cloud -Name aws).Name | Should -Be 'PlatformTools.Aws'
        (Find-PltfExtension -Kind Cloud -Name azure).Name | Should -Be 'PlatformTools.Azure'
    }

    It 'reports a name no extension declares' {
        { Find-PltfExtension -Kind Cloud -Name gcp } | Should -Throw '*gcp*'
    }
}
