<#
.SYNOPSIS
Shows a log on the screen with scrolling, search and follow, optionally while a command writes it.

.DESCRIPTION
With Task, the command's output is added to the log as it arrives, and Ctrl-C stops the command instead
of closing the menu. Returns Again when the user asks to run a finished command again.
#>
function Show-LogView {
    [CmdletBinding()]
    [OutputType([String])]
    param(
        [Parameter(Mandatory)]
        [Collections.IDictionary]$Screen,

        [Parameter(Mandatory)]
        [String]$Title,

        [Parameter(Mandatory)]
        [String]$Path,

        [Collections.IDictionary]$Task
    )

    # Braille dots that turn, written as codes so the file stays ASCII.
    $spinner = [Char[]](0x280B, 0x2819, 0x2839, 0x2838, 0x283C, 0x2834, 0x2826, 0x2827, 0x2807, 0x280F)
    $log = @{ Path = $Path; Line = [Collections.Generic.List[String]]::new(); Position = 0 }
    $timer = [Diagnostics.Stopwatch]::StartNew()
    $isFollowing = $true
    $offset = 0
    $search = ''
    $typed = $null
    $notice = ''
    $shown = ''
    while ($true) {
        if ($Task -and -not $Task.Result) { Update-MenuTask -Task $Task }
        $isRunning = $Task -and -not $Task.Result
        if (-not $isRunning) { $timer.Stop() }
        $hasNew = Read-LogTail -Log $log

        # The spinner changes the state ten times a second; otherwise only news or a key does.
        $tick = $isRunning ? [Int32]($timer.ElapsedMilliseconds / 100) : 0
        $state = "$tick|$(& $Screen.GetSize)|$offset|$isFollowing|$typed|$notice|$($Task.Result)"
        if ($hasNew -or $state -ne $shown) {
            $status = if ($isRunning) { "$($spinner[$tick % $spinner.Length]) $($timer.Elapsed.ToString('mm\:ss'))" }
            elseif ($Task) { "$($Task.Result) after $($timer.Elapsed.ToString('mm\:ss'))" }
            elseif ($isFollowing) { 'following' }
            $hint = if ($null -ne $typed) { "/$typed" }
            elseif ($isRunning) { 'Ctrl-C stop  Up/Down scroll  f follow  / search' }
            else { "Esc back  $($Task ? 'r run again  ' : '')Up/Down PgUp/PgDn scroll  f follow  / search  n next" }
            $view = @{
                Title  = "$Title  $status  $notice"
                Row    = $log.Line.Count ? $log.Line : @('(no output yet)')
                Offset = $isFollowing ? [Int32]::MaxValue : $offset
                Hint   = $hint
                Tone   = $Task.Result -eq 'failed' ? 'Bad' : ($Task.Result -eq 'succeeded' ? 'Good' : 'Title')
            }
            $layout = Write-MenuScreen -Screen $Screen -View $view
            $offset = $layout.Offset
            $shown = "$tick|$(& $Screen.GetSize)|$offset|$isFollowing|$typed|$notice|$($Task.Result)"
        }

        $key = Read-MenuKey -Screen $Screen
        if (-not $key) { continue }
        if ($key -eq 'CtrlC') {
            if ($isRunning) { Stop-MenuTask -Task $Task; continue }
            $Screen.Quit = $true
            return
        }
        $find = $false
        if ($null -ne $typed) {
            switch ($key) {
                'Escape' { $typed = $null }
                'Backspace' { $typed = $typed -replace '.$' }
                'Enter' { $search = $typed; $typed = $null; $find = $true }
                default { if ($key.Length -eq 1) { $typed += $key } }
            }
        }
        else {
            $notice = ''
            $move = switch -CaseSensitive ($key) {
                'UpArrow' { -1 }
                'DownArrow' { 1 }
                'PageUp' { 0 - $layout.BodyRows }
                'PageDown' { $layout.BodyRows }
                'Home' { 0 - $log.Line.Count }
                'End' { $isFollowing = $true }
                'f' { $isFollowing = -not $isFollowing }
                '/' { $typed = '' }
                'n' { $find = $true }
                { $_ -in 'Escape', 'q' } { if (-not $isRunning) { return } }
                'r' { if ($Task -and -not $isRunning) { return 'Again' } }
            }
            if ($move) {
                $isFollowing = $false
                $last = [Math]::Max(0, $log.Line.Count - $layout.BodyRows)
                $offset = [Math]::Clamp($offset + $move, 0, $last)
            }
        }
        if ($find -and $search) {
            $isMatch = [Predicate[String]] { $args[0].Contains($search, 'OrdinalIgnoreCase') }
            $found = $log.Line.FindIndex([Math]::Min($offset + 1, $log.Line.Count), $isMatch)
            if ($found -lt 0) { $found = $log.Line.FindIndex($isMatch) }
            if ($found -lt 0) { $notice = "no match for '$search'" }
            else {
                $isFollowing = $false
                $offset = $found
                $notice = "line $($found + 1) has '$search'"
            }
        }
    }
}
