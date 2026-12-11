<#
.SYNOPSIS
Builds the complete environment for a child process.

.DESCRIPTION
Starts from the operating system variables a process needs to run, copied from this process when
set, adds the PassThrough names, then applies Values. A null value removes a variable. Everything
else in this process's environment, including credentials, stays out of the child.

.PARAMETER Values
Variables to set in the child.

.PARAMETER PassThrough
Further variable names to copy from this process when set.

.EXAMPLE
New-PltfEnvironment -Values @{ DATABASE_URL = $url } -PassThrough 'AWS_PROFILE'
#>
function New-PltfEnvironment {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Returns a new dictionary and changes no state.'
    )]
    [CmdletBinding()]
    [OutputType([Collections.Hashtable])]
    param(
        [Collections.IDictionary]$Values = @{},

        [String[]]$PassThrough = @()
    )

    $system = if ($IsWindows) {
        @(
            'PATH', 'PATHEXT', 'SystemRoot', 'SystemDrive', 'windir', 'ComSpec', 'TEMP', 'TMP',
            'USERPROFILE', 'HOMEDRIVE', 'HOMEPATH', 'APPDATA', 'LOCALAPPDATA', 'ProgramData',
            'ProgramFiles', 'ProgramFiles(x86)', 'CommonProgramFiles', 'NUMBER_OF_PROCESSORS',
            'PROCESSOR_ARCHITECTURE', 'OS', 'COMPUTERNAME', 'USERNAME', 'DOTNET_ROOT'
        )
    }
    else {
        @('PATH', 'HOME', 'USER', 'LOGNAME', 'SHELL', 'LANG', 'LC_ALL', 'TMPDIR', 'TERM', 'DOTNET_ROOT')
    }

    $environment = [Collections.Hashtable]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($name in $system + $PassThrough) {
        $value = [Environment]::GetEnvironmentVariable($name)
        if ($null -ne $value) { $environment[$name] = $value }
    }
    foreach ($entry in $Values.GetEnumerator()) {
        if ($null -eq $entry.Value) { $environment.Remove($entry.Key) }
        else { $environment[$entry.Key] = [String]$entry.Value }
    }
    $environment
}
