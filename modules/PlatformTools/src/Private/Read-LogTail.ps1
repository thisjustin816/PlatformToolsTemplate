<#
.SYNOPSIS
Adds what was written to a log since the last call to the lines already read.

.DESCRIPTION
Log is a hashtable with Path, Line and Position. Only complete lines are read, starting near the end
of a large log.
When a shorter file has replaced the log, reading starts over. Returns whether anything changed.
#>
function Read-LogTail {
    [CmdletBinding()]
    [OutputType([Boolean])]
    param(
        [Parameter(Mandatory)]
        [Collections.IDictionary]$Log
    )

    $file = Get-Item -LiteralPath $Log.Path -ErrorAction Ignore
    if (-not $file -or $file.Length -eq $Log.Position) { return $false }
    if ($file.Length -lt $Log.Position) {
        $Log.Line.Clear()
        $Log.Position = 0
    }
    if ($Log.Position -eq 0) { $Log.Position = [Math]::Max(0, $file.Length - 2MB) }

    # Get-Content cannot continue from a byte position, and a service may still be writing the file.
    $stream = [IO.File]::Open($file.FullName, 'Open', 'Read', 'ReadWrite, Delete')
    try {
        $null = $stream.Seek($Log.Position, 'Begin')
        $bytes = [Byte[]]::new($file.Length - $Log.Position)
        $count = $stream.Read($bytes, 0, $bytes.Length)
    }
    finally { $stream.Dispose() }
    # Stop at the last line end, so neither a line nor a character is read in halves.
    $end = [Array]::LastIndexOf($bytes, [Byte]10, $count - 1) + 1
    if ($end -eq 0) { return $false }
    $Log.Position += $end
    $lines = [Text.Encoding]::UTF8.GetString($bytes, 0, $end) -split '\r?\n'
    $Log.Line.AddRange([String[]]@($lines | Select-Object -SkipLast 1))
    $true
}
