<#
.SYNOPSIS
Example orders service: reports which dependencies it was given.
#>
$ErrorActionPreference = 'Stop'
$listener = [Net.HttpListener]::new()
$listener.Prefixes.Add("http://127.0.0.1:$env:PORT/")
$listener.Start()
Write-Host "orders listening on port $env:PORT"
try {
    while ($listener.IsListening) {
        $context = $listener.GetContext()
        $body = [Text.Encoding]::UTF8.GetBytes((@{
                    Service     = 'orders'
                    HasDatabase = [Boolean]$env:DATABASE_URL
                    CatalogUrl  = $env:CATALOG_URL
                } | ConvertTo-Json -Compress))
        $context.Response.ContentType = 'application/json'
        $context.Response.OutputStream.Write($body, 0, $body.Length)
        $context.Response.Close()
    }
}
finally {
    $listener.Close()
}
