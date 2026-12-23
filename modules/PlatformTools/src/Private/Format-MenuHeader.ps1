<#
.SYNOPSIS
Returns the menu's header box: a titled panel with one row for each entry.

.DESCRIPTION
An entry has a Label, a Text, an optional State shown between them and an optional Style for the state,
or for the text when there is no state. Entries that do not fit in MaximumRows are counted in the last
row.
#>
function Format-MenuHeader {
    [CmdletBinding()]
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
    $shown = $Entry
    if ($Entry.Count -gt $MaximumRows) {
        $shown = @($Entry | Select-Object -First ($MaximumRows - 1))
        $shown += @{ Label = ''; Text = "and $($Entry.Count - $shown.Count) more"; Style = 'Muted' }
    }
    # The panel's border and padding take two cells on each side.
    $inner = $Width - 4
    $longestLabel = ($shown.ForEach({ ([String]$_.Label).Length }) | Measure-Object -Maximum).Maximum
    $labelWidth = [Math]::Min(24, $longestLabel + 2)
    $stateWidth = ($shown.ForEach({ ([String]$_.State).Length }) | Measure-Object -Maximum).Maximum + 2

    $rows = foreach ($row in $shown) {
        $grid = [Spectre.Console.Grid]::new()
        $room = $inner - $labelWidth
        $cells = [Collections.Generic.List[Object]]::new()
        $cells.Add(@{ Text = $row.Label; Width = $labelWidth; Style = $style.Muted })
        if ($row.State) {
            $size = [Math]::Min($stateWidth, $room - 1)
            $cells.Add(@{ Text = $row.State; Width = $size; Style = $style[[String]$row.Style] })
            $room -= $size
        }
        $cells.Add(@{ Text = $row.Text; Width = $room; Style = $row.State ? '' : $style[[String]$row.Style] })
        foreach ($cell in $cells) {
            $column = [Spectre.Console.GridColumn]::new()
            $column.Width = $cell.Width
            $column.Padding = [Spectre.Console.Padding]::new(0)
            $null = $grid.AddColumn($column)
        }
        $lines = $cells | ForEach-Object { New-MenuLine -Text $_.Text -Width $_.Width -Style $_.Style }
        $grid.AddRow([Spectre.Console.Rendering.IRenderable[]]@($lines))
    }
    # A panel title is markup, where brackets have a meaning.
    $name = [Spectre.Console.Markup]::Escape($Title)
    $content = [Spectre.Console.Rows]::new([Spectre.Console.Rendering.IRenderable[]]@($rows))
    $panel = [Spectre.Console.Panel]::new($content)
    $panel.Header = [Spectre.Console.PanelHeader]::new("[$($style.Title)]$name[/]")
    $panel.Border = [Spectre.Console.BoxBorder]::Rounded
    $panel.BorderStyle = [Spectre.Console.Style]::Parse($style.Border)
    $panel.Width = $Width
    $panel
}
