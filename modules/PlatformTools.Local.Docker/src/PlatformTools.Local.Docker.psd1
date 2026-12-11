@{
    RootModule           = 'PlatformTools.Local.Docker.psm1'
    ModuleVersion        = '0.1.0'
    GUID                 = 'db4406f9-c29e-4d11-8dfe-e839d2f8e75a'
    Author               = ''
    CompanyName          = ''
    Copyright            = ''
    Description          = 'Local resource binding that runs databases, queues and emulators as Docker containers.'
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
        PlatformToolsLocal = @{
            Name = 'docker'
        }
    }
}
