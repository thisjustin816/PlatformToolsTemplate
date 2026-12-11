@{
    RootModule           = 'PlatformTools.psm1'
    ModuleVersion        = '0.1.0'
    GUID                 = '75fdac9d-e2e6-498c-8f93-4fb822175b41'
    Author               = ''
    CompanyName          = ''
    Copyright            = ''
    Description          = 'Workspace, build, test and run commands for products made of services and resources.'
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
        PSData = @{
            Tags         = @('PSEdition_Core')
            ProjectUri   = ''
            ReleaseNotes = ''
            Prerelease   = ''
        }
    }
}
