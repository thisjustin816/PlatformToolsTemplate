<#
.SYNOPSIS
Returns the per-user directory for run records, logs and remembered choices, creating it when missing.

.DESCRIPTION
Uses PLATFORMTOOLS_STATE when set, otherwise a PlatformTools directory in the user's local
application data. With Product, returns that product's directory. Nothing in it is a secret, but logs
hold whatever services print, so on macOS and Linux only the user can open it. On Windows the local
application data directory already has that restriction.
#>
function Get-StateDirectory {
    [CmdletBinding()]
    [OutputType([String])]
    param(
        [String]$Product
    )

    $root = $env:PLATFORMTOOLS_STATE
    if (-not $root) {
        $data = [Environment]::GetFolderPath('LocalApplicationData', 'Create')
        $root = Join-Path $data 'PlatformTools'
    }
    $isNew = -not (Test-Path -LiteralPath $root)
    $directory = (New-Item -ItemType Directory -Path $root -Force).FullName
    if ($isNew -and -not $IsWindows) {
        # No cmdlet sets Unix permissions.
        [IO.File]::SetUnixFileMode($directory, [IO.UnixFileMode]'UserRead, UserWrite, UserExecute')
    }
    if ($Product) {
        $directory = (New-Item -ItemType Directory -Path (Join-Path $directory $Product) -Force).FullName
    }
    $directory
}
