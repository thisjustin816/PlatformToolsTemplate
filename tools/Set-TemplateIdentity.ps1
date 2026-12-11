#Requires -Version 7.4
<#
.SYNOPSIS
Renames the module prefix and command noun prefix throughout a copy of the template.

.DESCRIPTION
Reads the current identity from template.psd1 and replaces it in file contents and in file and
directory names:

- the module name in its written, upper-case and lower-case forms, as in PlatformTools.Core,
  PLATFORMTOOLS_CONFIG and platformtools.product;
- the noun prefix of commands, as in Start-PltfProduct.

Then records the new identity in template.psd1. Run it again to change the identity later. Commit or
stash other changes first, so the rename is its own reviewable diff and easy to undo.

.PARAMETER Name
New module name, such as ContosoTools.

.PARAMETER Prefix
New command noun prefix, such as Cto.

.EXAMPLE
./tools/Set-TemplateIdentity.ps1 -Name ContosoTools -Prefix Cto
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)]
    [ValidatePattern('^[A-Z][A-Za-z0-9]*$')]
    [String]$Name,

    [Parameter(Mandatory)]
    [ValidatePattern('^[A-Z][A-Za-z0-9]*$')]
    [String]$Prefix
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Path $PSScriptRoot -Parent
$identityPath = Join-Path $root 'template.psd1'
$current = Import-PowerShellDataFile -LiteralPath $identityPath

$commandPattern = "(?<=\b[A-Z][a-z]+-)$([Regex]::Escape($current.Prefix))(?=[A-Z])"
# A list rather than a hashtable, because hashtable keys ignore case and these differ only in case.
$replacements = @(
    [Tuple]::Create($current.Name, $Name)
    [Tuple]::Create($current.Name.ToUpperInvariant(), $Name.ToUpperInvariant())
    [Tuple]::Create($current.Name.ToLowerInvariant(), $Name.ToLowerInvariant())
)

<#
.SYNOPSIS
Applies the identity replacements to one string.
#>
function Convert-Identity {
    param([String]$Text)
    foreach ($pair in $replacements) { $Text = $Text.Replace($pair.Item1, $pair.Item2) }
    [Regex]::Replace($Text, $commandPattern, $Prefix)
}

$textExtensions = @('.ps1', '.psm1', '.psd1', '.md', '.yml', '.yaml', '.json')
$items = Get-ChildItem -LiteralPath $root -Recurse -Force |
    Where-Object { $_.FullName -notmatch '[\\/](\.git|out)([\\/]|$)' }

foreach ($file in $items | Where-Object { -not $_.PSIsContainer -and $_.Extension -in $textExtensions }) {
    $text = [IO.File]::ReadAllText($file.FullName)
    $converted = Convert-Identity -Text $text
    if ($file.FullName -eq $identityPath) {
        $converted = $converted -replace "(?m)^(\s*Prefix\s*=\s*)'[^']*'", "`$1'$Prefix'"
    }
    if ($converted -cne $text -and $PSCmdlet.ShouldProcess($file.FullName, 'Update identity')) {
        [IO.File]::WriteAllText($file.FullName, $converted, [Text.UTF8Encoding]::new($false))
    }
}

# Deepest paths first, so a directory rename does not invalidate the paths beneath it.
foreach ($item in $items | Sort-Object { $_.FullName.Length } -Descending) {
    $newName = Convert-Identity -Text $item.Name
    if ($newName -cne $item.Name -and $PSCmdlet.ShouldProcess($item.FullName, "Rename to $newName")) {
        Rename-Item -LiteralPath $item.FullName -NewName $newName
    }
}
