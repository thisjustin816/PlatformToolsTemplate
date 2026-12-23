<#
.SYNOPSIS
Lets the user pick an item and returns its Value, or nothing when they go back.

.DESCRIPTION
GetView returns a hashtable with Title, Item and optionally Header and Detail. Each item has a Label, a
Value and an optional Key that picks it directly. GetView runs again whenever GetVersion returns
something new, so status shown in the header stays current while the menu waits. Without a screen the
items are listed once with numbers to type.
#>
function Select-MenuItem {
    [CmdletBinding()]
    [OutputType([String])]
    param(
        [Collections.IDictionary]$Screen,

        [Parameter(Mandatory)]
        [ScriptBlock]$GetView,

        [ScriptBlock]$GetVersion = { 0 },

        [String]$Selected,

        [Switch]$IsHome
    )

    if (-not $Screen) {
        $view = & $GetView
        Write-MenuText -Text "`n$($view.Header.Title ?? $view.Title)"
        foreach ($entry in $view.Header.Entry) {
            Write-MenuText -Text "  $($entry.Label)  $($entry.State) $($entry.Text)"
        }
        for ($index = 0; $index -lt $view.Item.Count; $index++) {
            Write-MenuText -Text "  $($index + 1). $($view.Item[$index].Label)"
        }
        $answer = Read-Host -Prompt "Number, or Enter to $($IsHome ? 'quit' : 'go back')"
        $number = 0
        if ([Int32]::TryParse($answer, [Ref]$number) -and $number -ge 1 -and $number -le $view.Item.Count) {
            return $view.Item[$number - 1].Value
        }
        return
    }

    $version = $null
    $size = $null
    $showHelp = $false
    $isDirty = $true
    while ($true) {
        $newVersion = & $GetVersion
        $newSize = & $Screen.GetSize
        if ($isDirty -or $newVersion -ne $version -or "$newSize" -ne $size) {
            $version = $newVersion
            $size = "$newSize"
            $view = & $GetView
            $items = @($view.Item)
            # Follow the item rather than the row, because items can come and go as status changes.
            $cursor = [Math]::Max(0, [Array]::FindIndex($items, [Predicate[Object]] { $args[0].Value -ceq $Selected }))
            $Selected = $items[$cursor].Value
            $labelWidth = ($items.ForEach({ $_.Label.Length }) | Measure-Object -Maximum).Maximum
            $view.Row = @($items | ForEach-Object {
                    $_.Key ? "$($_.Label.PadRight($labelWidth))  [$($_.Key)]" : $_.Label
                })
            $view.Selected = $cursor
            $view.Hint = if ($showHelp) {
                "Up/Down move  Enter or a letter selects  $($IsHome ? '' : 'Esc back  ')Ctrl-C quit"
            }
            else { 'Up/Down move  Enter select  ? help' }
            $layout = Write-MenuScreen -Screen $Screen -View $view
            $isDirty = $false
        }

        $key = Read-MenuKey -Screen $Screen
        if (-not $key) { continue }
        $isDirty = $true
        $target = switch ($key) {
            'CtrlC' { $Screen.Quit = $true; return }
            'Escape' { if (-not $IsHome) { return } }
            'Enter' { return $Selected }
            '?' { $showHelp = -not $showHelp }
            'UpArrow' { $cursor - 1 }
            'DownArrow' { $cursor + 1 }
            'PageUp' { $cursor - $layout.BodyRows }
            'PageDown' { $cursor + $layout.BodyRows }
            'Home' { 0 }
            'End' { $items.Count - 1 }
            default {
                $match = $items | Where-Object { $_.Key -ceq $key } | Select-Object -First 1
                if ($match) { return $match.Value }
            }
        }
        if ($null -ne $target) { $Selected = $items[[Math]::Clamp($target, 0, $items.Count - 1)].Value }
    }
}
