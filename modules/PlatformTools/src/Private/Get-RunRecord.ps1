<#
.SYNOPSIS
Returns the record of a product's background run, or nothing when there is none.

.DESCRIPTION
The background host writes its progress to run.json. The host may since have been killed or the
machine restarted, so a record that says it is active is checked against the host process. The
process is matched by its ID and start time, because an ID can be reused. State is starting, running,
failed, or exited when the host is gone without having recorded why.
#>
function Get-RunRecord {
    [CmdletBinding()]
    [OutputType([Collections.Hashtable])]
    param(
        [Parameter(Mandatory)]
        [String]$Product
    )

    $path = Join-Path (Get-StateDirectory -Product $Product) 'run.json'
    if (-not (Test-Path -LiteralPath $path)) { return }
    $record = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json -AsHashtable
    if ($record.State -notin @('starting', 'running')) { return $record }

    $now = [DateTime]::UtcNow
    if (-not $record.HostId) {
        # The host adds its ID once PowerShell has started.
        if (($now - [DateTime]::new($record.Created, 'Utc')).TotalSeconds -lt 60) { return $record }
    }
    else {
        $process = Get-Process -Id $record.HostId -ErrorAction Ignore
        # Linux derives start times from the boot clock, which can shift slightly between reads.
        if ($process -and
            [Math]::Abs($process.StartTime.ToUniversalTime().Ticks - $record.HostStarted) -lt 20000000) {
            return $record
        }
    }
    $record.State = 'exited'
    $record.Error = 'The background run ended without recording a reason, for example after a restart.'
    $record
}
