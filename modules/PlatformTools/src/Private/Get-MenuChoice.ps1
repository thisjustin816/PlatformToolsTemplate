<#
.SYNOPSIS
Returns what the menu remembers: the last product, and each product's profile and workspace.

.DESCRIPTION
A file that cannot be read counts as nothing remembered, because the menu can ask again.
#>
function Get-MenuChoice {
    [CmdletBinding()]
    [OutputType([Collections.Hashtable])]
    param()

    $path = Join-Path (Get-StateDirectory) 'menu.json'
    $saved = try { Get-Content -LiteralPath $path -Raw -ErrorAction Stop | ConvertFrom-Json -AsHashtable }
    catch { $null }
    @{ LastProduct = $saved.LastProduct; Products = $saved.Products ?? @{} }
}
