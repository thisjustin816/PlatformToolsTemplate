<#
.SYNOPSIS
Lays out one screen of the menu as styled rows that fit a terminal size.

.DESCRIPTION
View holds Title, Row, Hint and optionally Header with its Title and Entry, Selected, Offset, Detail and
Tone. The list scrolls so the selected row stays visible. The header is left out when the terminal is
too small to show it and still leave room for the list. Returns the rows, the first list row shown and
how many list rows fit.
#>
function Format-MenuFrame {
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param(
        [Parameter(Mandatory)]
        [Collections.IDictionary]$View,

        [Parameter(Mandatory)]
        [Int32]$Width,

        [Parameter(Mandatory)]
        [Int32]$Height
    )

    $style = Get-MenuStyle
    $parts = [Collections.Generic.List[Object]]::new()
    $headerRows = 0
    if ($View.Header -and $Width -ge 30 -and $Height -ge 12) {
        # The box takes two rows for its borders, and the list keeps at least five.
        $box = $View.Header
        $entryRows = $Height - 9
        $parts.Add((Format-MenuHeader @box -Width $Width -MaximumRows $entryRows -ErrorAction Stop))
        $headerRows = [Math]::Min($box.Entry.Count, $entryRows) + 2
    }
    $parts.Add((New-MenuLine -Text $View.Title -Width $Width -Style $style[($View.Tone ?? 'Title')]))

    $rows = @($View.Row)
    $hasSelection = $null -ne $View.Selected
    $detail = @($View.Detail | Where-Object { $_ })
    $bodyRows = [Math]::Max(1, $Height - $headerRows - $detail.Count - 2)
    $offset = [Int32]$View.Offset
    if ($hasSelection) { $offset = [Math]::Max(0, $View.Selected - $bodyRows + 1) }
    $offset = [Math]::Clamp($offset, 0, [Math]::Max(0, $rows.Count - $bodyRows))
    for ($index = $offset; $index -lt [Math]::Min($rows.Count, $offset + $bodyRows); $index++) {
        $isSelected = $hasSelection -and $index -eq $View.Selected
        $marker = $hasSelection ? ($isSelected ? '> ' : '  ') : ''
        $parts.Add((New-MenuLine -Text ($marker + $rows[$index]) -Width $Width `
                    -Style ($isSelected ? $style.Selected : '')))
    }
    foreach ($line in $detail) { $parts.Add((New-MenuLine -Text $line -Width $Width -Style $style.Muted)) }
    $parts.Add((New-MenuLine -Text $View.Hint -Width $Width -Style $style.Muted))
    $rendered = [Spectre.Console.Rows]::new([Spectre.Console.Rendering.IRenderable[]]$parts.ToArray())
    [PSCustomObject]@{
        Line     = @(ConvertTo-MenuRow -Renderable $rendered -Width $Width | Select-Object -First $Height)
        Offset   = $offset
        BodyRows = $bodyRows
    }
}
