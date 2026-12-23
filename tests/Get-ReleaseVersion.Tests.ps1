Describe 'Get-ReleaseVersion' {
    BeforeAll {
        $script = (Resolve-Path "$PSScriptRoot/../tools/Get-ReleaseVersion.ps1").Path
        $repository = Join-Path $TestDrive 'repository'
        $null = New-Item -ItemType Directory -Path $repository
        Set-Content -LiteralPath (Join-Path $repository 'template.psd1') -Value "@{ ReleaseLine = '1.2' }"
        function Add-Commit {
            & git -C $repository -c user.name=test -c user.email=test@example.test -c commit.gpgsign=false `
                commit --quiet --allow-empty --message 'Change'
        }
        & git init --quiet $repository
        Add-Commit
    }

    It 'starts a line at patch 0' {
        (& $script -RepositoryRoot $repository).Version | Should -Be '1.2.0'
    }

    It 'takes the patch after the highest tag of the line' {
        foreach ($tag in 'v1.2.9', 'v1.2.10', 'v1.20.40', 'v2.0.0', 'v1.2.11-beta') { & git -C $repository tag $tag }
        Add-Commit
        $version = & $script -RepositoryRoot $repository
        $version.Tag | Should -Be 'v1.2.11'
        $version.IsReleased | Should -BeFalse
    }

    It 'keeps the version of a commit that is already released' {
        & git -C $repository tag v1.2.11
        $version = & $script -RepositoryRoot $repository
        $version.Version | Should -Be '1.2.11'
        $version.IsReleased | Should -BeTrue
    }
}
