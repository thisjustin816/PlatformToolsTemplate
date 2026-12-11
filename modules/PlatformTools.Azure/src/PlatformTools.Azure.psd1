@{
    RootModule           = 'PlatformTools.Azure.psm1'
    ModuleVersion        = '0.1.0'
    GUID                 = '6a95cf56-4ce4-4665-9dd2-a358c6f72e8d'
    Author               = ''
    CompanyName          = ''
    Copyright            = ''
    Description          = 'Azure cloud binding: session checks and App Configuration and Key Vault lookups.'
    PowerShellVersion    = '7.4'
    CompatiblePSEditions = @('Core')
    FunctionsToExport    = @()
    CmdletsToExport      = @()
    VariablesToExport    = @()
    AliasesToExport      = @()
    RequiredModules      = @(
        @{ ModuleName = 'JBUtils'; ModuleVersion = '1.12.1' }
        @{ ModuleName = 'PlatformTools.Core'; ModuleVersion = '0.1.0' }
    )
    PrivateData          = @{
        PSData             = @{
            Tags         = @('PSEdition_Core')
            ProjectUri   = ''
            ReleaseNotes = ''
            Prerelease   = ''
        }
        PlatformToolsCloud = @{
            Name = 'azure'
        }
    }
}
