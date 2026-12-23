<#
.SYNOPSIS
Shows a view on the screen, rewriting only what changed, and returns its layout.
#>
function Write-MenuScreen {
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param(
        [Parameter(Mandatory)]
        [Collections.IDictionary]$Screen,

        [Parameter(Mandatory)]
        [Collections.IDictionary]$View
    )

    $size = & $Screen.GetSize
    # Writing the last column can wrap to the next row in some terminals.
    $width = [Math]::Max(1, $size.Width - 1)
    $height = [Math]::Max(1, $size.Height)
    $frame = Format-MenuFrame -View $View -Width $width -Height $height
    $isResized = $width -ne $Screen.Width -or $height -ne $Screen.Height
    $update = Get-FrameUpdate -Previous $Screen.Frame -Next $frame.Line -Clear:$isResized
    if ($update) { & $Screen.Write $update }
    $Screen.Frame = $frame.Line
    $Screen.Width = $width
    $Screen.Height = $height
    $frame
}
