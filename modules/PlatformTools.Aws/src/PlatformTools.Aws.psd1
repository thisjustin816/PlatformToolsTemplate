@{
    RootModule           = 'PlatformTools.Aws.psm1'
    ModuleVersion        = '0.1.0'
    GUID                 = '8cafca87-c1f5-42fe-acbe-2f486f10c4eb'
    Author               = ''
    CompanyName          = ''
    Copyright            = ''
    Description          = 'AWS cloud binding: session checks and Parameter Store and Secrets Manager lookups.'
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
            Name = 'aws'
        }
    }
}
