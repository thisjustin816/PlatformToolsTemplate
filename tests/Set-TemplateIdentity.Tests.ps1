Describe 'Set-TemplateIdentity' {
    BeforeAll {
        $source = (Resolve-Path "$PSScriptRoot/..").Path
        $copy = Join-Path $TestDrive 'copy'
        $null = New-Item -ItemType Directory -Path $copy
        Get-ChildItem -LiteralPath $source -Force |
            Where-Object Name -NotIn @('.git', 'out') |
            Copy-Item -Destination $copy -Recurse -Force

        & (Join-Path $copy 'tools' 'Set-TemplateIdentity.ps1') -Name ContosoTools -Prefix Cto
    }

    It 'records the new identity' {
        $identity = Import-PowerShellDataFile -LiteralPath (Join-Path $copy 'template.psd1')
        $identity.Name | Should -Be 'ContosoTools'
        $identity.Prefix | Should -Be 'Cto'
    }

    It 'renames module directories and command files' {
        Test-Path -LiteralPath (Join-Path $copy 'modules' 'ContosoTools.Core' 'src' 'ContosoTools.Core.psd1') | Should -BeTrue
        Test-Path -LiteralPath (Join-Path $copy 'modules' 'ContosoTools' 'src' 'Public' 'Start-CtoProduct.ps1') | Should -BeTrue
        @(Get-ChildItem -LiteralPath $copy -Recurse -Force | Where-Object Name -Match 'PlatformTools|-Pltf') | Should -BeNullOrEmpty
    }

    It 'rewrites every form of the name and the command prefix in content' {
        $text = (Get-ChildItem -LiteralPath $copy -Recurse -File -Include *.ps1, *.psd1, *.md, *.yml |
                Get-Content -Raw) -join "`n"
        $text | Should -Not -Match 'PlatformTools|PLATFORMTOOLS|platformtools'
        $text | Should -Not -Match '\b[A-Z][a-z]+-Pltf[A-Z]'
        $text | Should -Match 'Start-CtoProduct'
        $text | Should -Match 'CONTOSOTOOLS_CONFIG'
        $text | Should -Match 'contosotools\.product'
    }

    It 'leaves words that merely contain the prefix alone' {
        $text = Get-Content -LiteralPath (Join-Path $copy 'modules' 'ContosoTools' 'src' 'Public' 'Start-CtoProduct.ps1') -Raw
        $text | Should -Match 'ShouldProcess'
    }
}
