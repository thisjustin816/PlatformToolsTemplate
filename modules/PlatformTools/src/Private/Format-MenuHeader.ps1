<#
.SYNOPSIS
Draws the menu's header box: a title in the border and one row for each entry.

.DESCRIPTION
An entry has a Label, a Text, an optional State shown between them and an optional Style for the state,
or for the text when there is no state. Entries that do not fit in MaximumRows are counted in the last
row.
#>
function Format-MenuHeader {
    [CmdletBinding()]
    [OutputType([String])]
    param(
        [Parameter(Mandatory)]
        [String]$Title,

        [Parameter(Mandatory)]
        [Collections.IDictionary[]]$Entry,

        [Parameter(Mandatory)]
        [Int32]$Width,

        [Int32]$MaximumRows = [Int32]::MaxValue
    )

    $style = Get-MenuStyle
    # Rounded box characters, written as codes so the file stays ASCII.
    $topLeft, $topRight, $bottomLeft, $bottomRight = [Char[]](0x256D, 0x256E, 0x2570, 0x256F)
    $line, $side = [String][Char]0x2500, [String][Char]0x2502
    $shown = $Entry
    if ($Entry.Count -gt $MaximumRows) {
        $shown = @($Entry | Select-Object -First ($MaximumRows - 1))
        $shown += @{ Label = ''; Text = "and $($Entry.Count - $shown.Count) more"; Style = 'Muted' }
    }
    $border = { param($Text) $style.Border ? ($style.Border + $Text + $PSStyle.Reset) : $Text }
    $inner = $Width - 4
    $longestLabel = ($shown.ForEach({ ([String]$_.Label).Length }) | Measure-Object -Maximum).Maximum
    $labelWidth = [Math]::Min(24, $longestLabel + 2)
    $stateWidth = ($shown.ForEach({ ([String]$_.State).Length }) | Measure-Object -Maximum).Maximum + 2

    $name = Format-MenuText -Text $Title -Width ([Math]::Max(1, $inner - 2))
    $nameWidth = (Format-MenuText -Text $name -Width $inner -Pad).TrimEnd().Length
    $styledName = Format-MenuText -Text $name -Width $inner -Style $style.Title
    $fill = $line * [Math]::Max(0, $Width - $nameWidth - 5)
    (& $border "$topLeft$line ") + $styledName + (& $border " $fill$topRight")
    foreach ($row in $shown) {
        $label = Format-MenuText -Text $row.Label -Width $labelWidth -Style $style.Muted -Pad
        $room = $inner - $labelWidth
        $state = ''
        if ($row.State) {
            $size = [Math]::Min($stateWidth, $room)
            $state = Format-MenuText -Text $row.State -Width $size -Style $style[[String]$row.Style] -Pad
            $room -= $size
        }
        $textStyle = $row.State ? '' : $style[[String]$row.Style]
        $text = Format-MenuText -Text $row.Text -Width $room -Style $textStyle -Pad
        (& $border "$side ") + $label + $state + $text + (& $border " $side")
    }
    & $border ([String]$bottomLeft + $line * ($Width - 2) + $bottomRight)
}
