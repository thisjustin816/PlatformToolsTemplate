BeforeAll {
    Import-Module -Name PlatformTools -Force
}

Describe 'Menu rendering' {
    BeforeAll {
        InModuleScope PlatformTools { Import-MenuRenderer }
        $noColor = $env:NO_COLOR
        # Plain rows have a length that can be compared with the terminal's width.
        $env:NO_COLOR = '1'
    }

    AfterAll { $env:NO_COLOR = $noColor }

    It 'cuts and cleans <Case>' -ForEach @(
        @{ Case = 'short text'; Text = 'short'; Expected = 'short' }
        @{ Case = 'text of the exact width'; Text = 'exactly8'; Expected = 'exactly8' }
        @{ Case = 'long text'; Text = 'longer than eight'; Expected = "longer $([Char]0x2026)" }
        @{ Case = 'text with control characters'; Text = "`e[31mred`e[0m`r`n"; Expected = 'red' }
        @{ Case = 'no text'; Text = $null; Expected = '' }
        @{ Case = 'text that looks like markup'; Text = '[red]x'; Expected = '[red]x' }
    ) {
        InModuleScope PlatformTools -Parameters $_ {
            $rows = @(ConvertTo-MenuRow -Renderable (New-MenuLine -Text $Text -Width 8) -Width 20)
            $rows | Should -HaveCount 1
            ($rows[0] -replace '\x1b\[[0-9;]*m').TrimEnd() | Should -BeExactly $Expected
        }
    }

    It 'draws a closed box of one width' {
        InModuleScope PlatformTools {
            $entries = @(
                @{ Label = 'Profile'; Text = 'local' }
                @{ Label = 'orders'; State = 'running'; Style = 'Good'; Text = 'http://127.0.0.1:3101/' + 'x' * 60 }
            )
            $panel = Format-MenuHeader -Title 'example' -Entry $entries -Width 50
            $box = @(ConvertTo-MenuRow -Renderable $panel -Width 50) -replace '\x1b\[[0-9;]*m'

            $box | Should -HaveCount 4
            $box.ForEach({ $_.Length }) | Sort-Object -Unique | Should -Be 50
            $box[0] | Should -Match 'example'
            $box[2] | Should -Match 'orders\s+running\s+http'
        }
    }

    It 'counts the entries that do not fit in the box' {
        InModuleScope PlatformTools {
            $entries = 1..10 | ForEach-Object { @{ Label = "service$_"; Text = 'ready' } }
            $panel = Format-MenuHeader -Title 'example' -Entry $entries -Width 40 -MaximumRows 4
            $box = @(ConvertTo-MenuRow -Renderable $panel -Width 40) -replace '\x1b\[[0-9;]*m'

            $box | Should -HaveCount 6
            $box[4] | Should -Match 'and 7 more'
        }
    }

    It 'fits <Width>x<Height> and keeps the selected row visible' -ForEach @(
        @{ Width = 100; Height = 40; HasBox = $true }
        @{ Width = 40; Height = 14; HasBox = $true }
        @{ Width = 25; Height = 14; HasBox = $false }
        @{ Width = 80; Height = 6; HasBox = $false }
    ) {
        InModuleScope PlatformTools -Parameters $_ {
            $view = @{
                Header   = @{ Title = 'example'; Entry = @(@{ Label = 'Profile'; Text = 'local' }) }
                Title    = 'Choose'
                Row      = 1..30 | ForEach-Object { "item $_" }
                Selected = 24
                Hint     = 'Enter select'
            }
            $frame = Format-MenuFrame -View $view -Width $Width -Height $Height
            $lines = $frame.Line -replace '\x1b\[[0-9;]*m'

            $lines.Count | Should -BeLessOrEqual $Height
            ($lines | Measure-Object -Property Length -Maximum).Maximum | Should -BeLessOrEqual $Width
            $lines.TrimEnd() | Should -Contain '> item 25'
            $lines[-1].TrimEnd() | Should -Be 'Enter select'
            ($lines[0][0] -eq [Char]0x256D) | Should -Be $HasBox
        }
    }

    It 'takes its colors from the manifest and otherwise uses the defaults' {
        InModuleScope PlatformTools {
            $settings = $ExecutionContext.SessionState.Module.PrivateData.PlatformToolsMenu
            (Get-MenuStyle).Border | Should -Be 'blue'
            (Get-MenuStyle).Muted | Should -Be 'grey'
            try {
                $settings.PrimaryColor = '#808000'
                $settings.SecondaryColor = 'olive'
                (Get-MenuStyle).Title | Should -Be 'bold #808000'
                (Get-MenuStyle).Muted | Should -Be 'olive'
            }
            finally { $settings.PrimaryColor = $settings.SecondaryColor = '' }
        }
    }

    It 'rewrites only the rows that changed' {
        InModuleScope PlatformTools {
            $update = Get-FrameUpdate -Previous 'a', 'b', 'c' -Next 'a', 'B', 'c'
            $update | Should -BeExactly "`e[?2026h`e[2;1HB`e[K`e[?2026l"
            Get-FrameUpdate -Previous 'a', 'b' -Next 'a', 'b' | Should -BeExactly ''
            Get-FrameUpdate -Previous 'a', 'b' -Next 'a' | Should -Match '\[2;1H'
            Get-FrameUpdate -Previous 'a' -Next 'a' -Clear | Should -Match '\[2J.*\[1;1Ha'
        }
    }
}

Describe 'Select-MenuItem' {
    BeforeAll {
        InModuleScope PlatformTools {
            Import-MenuRenderer
            function script:Get-FakeScreen {
                param([Object[]]$Key)
                $queue = [Collections.Generic.Queue[Object]]::new([Object[]]$Key)
                $written = [Collections.Generic.List[String]]::new()
                @{
                    Write   = { param($Text) $written.Add($Text) }.GetNewClosure()
                    ReadKey = {
                        if (-not $queue.Count) { throw 'The menu asked for more keys than the test has.' }
                        $next = $queue.Dequeue()
                        $isCtrl = $next -eq 'CtrlC'
                        $isLetter = $next.Length -eq 1
                        $char = $isLetter ? [Char]$next : [Char]0
                        $name = $isCtrl ? 'C' : ($isLetter ? 'A' : $next)
                        [ConsoleKeyInfo]::new($char, $name, $false, $false, $isCtrl)
                    }.GetNewClosure()
                    GetSize = { [PSCustomObject]@{ Width = 60; Height = 20 } }
                    Frame   = @()
                    Width   = 0
                    Height  = 0
                    Quit    = $false
                    Written = $written
                }
            }
            $script:getView = {
                @{
                    Title = 'Choose'
                    Item  = @(
                        @{ Label = 'First'; Value = 'one' }
                        @{ Label = 'Second'; Value = 'two' }
                        @{ Label = 'Third'; Value = 'three'; Key = 't' }
                    )
                }
            }
        }
    }

    It 'returns <Expected> for <Keys>' -ForEach @(
        @{ Keys = @('DownArrow', 'Enter'); Expected = 'two' }
        @{ Keys = @('End', 'UpArrow', 'Enter'); Expected = 'two' }
        @{ Keys = @('UpArrow', 'Enter'); Expected = 'one' }
        @{ Keys = @('t'); Expected = 'three' }
        @{ Keys = @('Escape'); Expected = $null }
    ) {
        InModuleScope PlatformTools -Parameters $_ {
            $screen = Get-FakeScreen -Key $Keys
            Select-MenuItem -Screen $screen -GetView $getView | Should -Be $Expected
            $screen.Quit | Should -BeFalse
        }
    }

    It 'quits on Ctrl-C and stays on the home menu on Escape' {
        InModuleScope PlatformTools {
            $screen = Get-FakeScreen -Key 'Escape', 'CtrlC'
            Select-MenuItem -Screen $screen -GetView $getView -IsHome | Should -BeNullOrEmpty
            $screen.Quit | Should -BeTrue
        }
    }

    It 'moves the marker without redrawing the other rows' {
        InModuleScope PlatformTools {
            $screen = Get-FakeScreen -Key 'DownArrow', 'Enter'
            $null = Select-MenuItem -Screen $screen -GetView $getView
            $screen.Written | Should -HaveCount 2
            [Regex]::Matches($screen.Written[1], '\[\d+;1H') | Should -HaveCount 2
        }
    }

    It 'offers numbered prompts without a screen' {
        InModuleScope PlatformTools {
            Mock Write-MenuText {}
            Mock Read-Host { '2' }
            Select-MenuItem -GetView $getView | Should -Be 'two'
            Mock Read-Host { '' }
            Select-MenuItem -GetView $getView | Should -BeNullOrEmpty
        }
    }
}

Describe 'Import-MenuRenderer' {
    It 'says how to install a missing module' {
        InModuleScope PlatformTools {
            Mock Import-Module { throw 'not found' }
            { Import-MenuRenderer } | Should -Throw '*Run ./build.ps1*Install-PSResource*'
        }
    }
}

Describe 'Read-LogTail' {
    It 'reads complete lines as they arrive and starts over when the log is replaced' {
        InModuleScope PlatformTools -Parameters @{ Path = Join-Path $TestDrive 'service.log' } {
            $log = @{ Path = $Path; Line = [Collections.Generic.List[String]]::new(); Position = 0 }
            Read-LogTail -Log $log | Should -BeFalse

            [IO.File]::WriteAllText($Path, "first`nsec")
            Read-LogTail -Log $log | Should -BeTrue
            $log.Line | Should -Be @('first')

            [IO.File]::AppendAllText($Path, "ond`n")
            $null = Read-LogTail -Log $log
            $log.Line | Should -Be @('first', 'second')
            Read-LogTail -Log $log | Should -BeFalse

            [IO.File]::WriteAllText($Path, "new`n")
            $null = Read-LogTail -Log $log
            $log.Line | Should -Be @('new')
        }
    }
}
