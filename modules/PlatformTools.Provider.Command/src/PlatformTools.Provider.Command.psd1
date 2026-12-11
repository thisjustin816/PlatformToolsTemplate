@{
    RootModule           = 'PlatformTools.Provider.Command.psm1'
    ModuleVersion        = '0.1.0'
    GUID                 = '3d8f1603-16a5-40cd-accd-ee892834773c'
    Author               = ''
    CompanyName          = ''
    Copyright            = ''
    Description          = 'Stack provider that runs the commands a component declares.'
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
        PSData                = @{
            Tags         = @('PSEdition_Core')
            ProjectUri   = ''
            ReleaseNotes = ''
            Prerelease   = ''
        }
        PlatformToolsProvider = @{
            Stack        = 'command'
            Capabilities = @('build', 'test', 'run')
        }
    }
}
