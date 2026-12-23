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
    $lines = [Collections.Generic.List[String]]::new()
    if ($View.Header -and $Width -ge 30 -and $Height -ge 12) {
        # The box takes two rows for its borders, and the list keeps at least five.
        $box = $View.Header
        $header = Format-MenuHeader @box -Width $Width -MaximumRows ($Height - 9) -ErrorAction Stop
        $lines.AddRange([String[]]@($header))
    }
    $lines.Add((Format-MenuText -Text $View.Title -Width $Width -Style $style[($View.Tone ?? 'Title')]))

    $rows = @($View.Row)
    $hasSelection = $null -ne $View.Selected
    $detail = @($View.Detail | Where-Object { $_ })
    $bodyRows = [Math]::Max(1, $Height - $lines.Count - $detail.Count - 1)
    $offset = [Int32]$View.Offset
    if ($hasSelection) { $offset = [Math]::Max(0, $View.Selected - $bodyRows + 1) }
    $offset = [Math]::Clamp($offset, 0, [Math]::Max(0, $rows.Count - $bodyRows))
    for ($index = $offset; $index -lt [Math]::Min($rows.Count, $offset + $bodyRows); $index++) {
        $isSelected = $hasSelection -and $index -eq $View.Selected
        $marker = $hasSelection ? ($isSelected ? '> ' : '  ') : ''
        $lines.Add((Format-MenuText -Text ($marker + $rows[$index]) -Width $Width `
                    -Style ($isSelected ? $style.Selected : '')))
    }
    foreach ($line in $detail) { $lines.Add((Format-MenuText -Text $line -Width $Width -Style $style.Muted)) }
    $lines.Add((Format-MenuText -Text $View.Hint -Width $Width -Style $style.Muted))
    [PSCustomObject]@{
        Line     = @($lines | Select-Object -First $Height)
        Offset   = $offset
        BodyRows = $bodyRows
    }
}
