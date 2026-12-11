@{
    RootModule           = 'PlatformTools.Core.psm1'
    ModuleVersion        = '0.1.0'
    GUID                 = '2e5703a4-c05d-4b03-a52b-58bf2a36616f'
    Author               = ''
    CompanyName          = ''
    Copyright            = ''
    Description          = 'Product configuration, profiles, bindings and run plans.'
    PowerShellVersion    = '7.4'
    CompatiblePSEditions = @('Core')
    FunctionsToExport    = @()
    CmdletsToExport      = @()
    VariablesToExport    = @()
    AliasesToExport      = @()
    RequiredModules      = @(
        @{ ModuleName = 'JBUtils'; ModuleVersion = '1.12.1' }
    )
    PrivateData          = @{
        PSData = @{
            Tags         = @('PSEdition_Core')
            ProjectUri   = ''
            ReleaseNotes = ''
            Prerelease   = ''
        }
    }
}
