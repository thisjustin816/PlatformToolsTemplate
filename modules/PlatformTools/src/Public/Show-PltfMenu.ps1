<#
.SYNOPSIS
Opens a menu to start, stop, build, test and watch a product.

.DESCRIPTION
Opens the last product used, with the profile last chosen for it. The menu has its own screen, updates
in place and returns the terminal as it was. Services it starts run in the background and keep running
after the menu and the terminal close. Every action runs one of this module's commands, which its log
shows. In a terminal that cannot redraw in place, the menu asks for numbers instead.

.PARAMETER Product
Product to open instead of the last one used.

.PARAMETER ConfigRoot
Configuration directory that holds products/.

.EXAMPLE
Show-PltfMenu
#>
function Show-PltfMenu {
    [CmdletBinding()]
    [OutputType([Void])]
    param(
        [String]$Product,

        [String]$ConfigRoot
    )

    $products = @(Get-PltfProductName -ConfigRoot $ConfigRoot)
    if (-not $products) { throw 'No products are configured. Add one under config/products.' }
    if ($Product -and $Product -notin $products) { throw "Product '$Product' has no configuration." }
    $quote = { param($Text) "'" + ($Text -replace "'", "''") + "'" }
    $screen = New-MenuScreen
    $watch = $null
    $lastAction = ''
    try {
        if ($screen) { Open-MenuScreen -Screen $screen }
        $saved = Get-MenuChoice
        if (-not $Product -and $saved.LastProduct -in $products) { $Product = $saved.LastProduct }
        if (-not $Product) {
            $Product = $products.Count -eq 1 ? $products[0] :
            (Select-MenuName -Screen $screen -Title 'Choose a product' -Name $products)
        }

        while ($Product -and -not $screen.Quit) {
            if (-not $watch) {
                $definition = Get-PltfProduct -Name $Product -ConfigRoot $ConfigRoot
                $choice = (Get-MenuChoice).Products[$Product] ?? @{}
                $profiles = @(@('local') + @($definition.Profiles.Keys) | Sort-Object -Unique)
                $profileName = $choice.ProfileName -in $profiles ? $choice.ProfileName : 'local'
                $root = Resolve-ComponentDirectory -Product $definition -WorkspaceRoot $choice.WorkspaceRoot
                Save-MenuChoice -Product $Product
                # Only what differs from the defaults, so the command a log shows is short enough to reuse.
                $common = "-Product $Product"
                if ($ConfigRoot) { $common += " -ConfigRoot $(& $quote $definition.ConfigRoot)" }
                $workspace = $choice.WorkspaceRoot ? " -WorkspaceRoot $(& $quote $root)" : ''
                $watch = Start-StatusWatch -Product $definition
                if (-not $screen) {
                    # Numbered prompts are written once, so give the first status a moment to arrive.
                    $null = [Threading.SpinWait]::SpinUntil({ $watch.Version -gt 0 }, 5000)
                }
            }

            $action = Select-MenuItem -Screen $screen -Selected $lastAction -IsHome -GetVersion {
                "$($watch.Version) $((Get-RunRecord -Product $Product).State)"
            } -GetView {
                $isActive = (Get-RunRecord -Product $Product).State -in @('starting', 'running')
                $items = @(
                    $isActive ? @{ Label = 'Stop'; Key = 's'; Value = 'stop' } :
                    @{ Label = 'Start in the background'; Key = 's'; Value = 'start' }
                    @{ Label = 'Build'; Key = 'b'; Value = 'build' }
                    @{ Label = 'Test'; Key = 't'; Value = 'test' }
                    @{ Label = 'Logs'; Key = 'l'; Value = 'logs' }
                    @{ Label = "Profile ($profileName)"; Key = 'p'; Value = 'profile' }
                    if (-not $isActive -and $watch.Status) {
                        @{ Label = 'Clear the last run'; Key = 'x'; Value = 'stop' }
                    }
                    if ($products.Count -gt 1) { @{ Label = 'Switch product'; Key = 'w'; Value = 'switch' } }
                    @{ Label = 'Quit'; Key = 'q'; Value = 'quit' }
                )
                $header = Get-MenuHeader `
                    -Product $definition -ProfileName $profileName -WorkspaceRoot $root -Watch $watch
                @{ Title = 'Home'; Header = $header; Item = $items }
            }
            if (-not $action -or $action -eq 'quit') { break }
            $lastAction = $action

            $command = ''
            switch ($action) {
                'start' {
                    $command = "Start-PltfProduct $common -ProfileName $(& $quote $profileName)$workspace " +
                    '-Background -Confirm:$false'
                }
                'stop' { $command = "Stop-PltfProduct $common -Confirm:`$false" }
                { $_ -in 'build', 'test' } {
                    $services = @($definition.Components.Keys | Where-Object {
                            $definition.Components[$_].Kind -eq 'service'
                        } | Sort-Object)
                    $target = Select-MenuName -Screen $screen -Title "$action which service?" `
                        -Name (@('all') + $services) -Selected $choice.Target
                    if ($target) {
                        $choice.Target = $target
                        Save-MenuChoice -Product $Product -Choice @{ Target = $target }
                        $command = $action -eq 'build' ? 'Invoke-PltfBuild' : 'Invoke-PltfTest'
                        $command += " $common$workspace -Confirm:`$false"
                        if ($target -ne 'all') { $command += " -Component $(& $quote $target)" }
                    }
                }
                'profile' {
                    $name = Select-MenuName -Screen $screen -Title 'Choose a profile' -Name $profiles `
                        -Selected $profileName
                    if ($name) {
                        $profileName = $name
                        Save-MenuChoice -Product $Product -Choice @{ ProfileName = $name }
                    }
                }
                'logs' {
                    $state = Get-StateDirectory -Product $Product
                    $logs = [ordered]@{}
                    foreach ($log in Get-ChildItem -Path (Join-Path $state 'logs' '*.log')) {
                        $logs["$($log.BaseName) (latest background run)"] = $log.FullName
                    }
                    foreach ($log in Get-ChildItem -Path (Join-Path $state 'history' '*.log') |
                            Sort-Object -Property Name -Descending) {
                        $logs[$log.BaseName] = $log.FullName
                    }
                    $name = Select-MenuName -Screen $screen -Title ($logs.Count ? 'Open a log' : 'No logs yet') `
                        -Name (@($logs.Keys) + @('Back'))
                    if ($name -and $logs[$name]) {
                        if ($screen) { $null = Show-LogView -Screen $screen -Title $name -Path $logs[$name] }
                        else { Get-Content -LiteralPath $logs[$name] -Tail 100 | ForEach-Object { Write-MenuText $_ } }
                    }
                }
                'switch' {
                    $name = Select-MenuName -Screen $screen -Title 'Switch product' -Name $products -Selected $Product
                    if ($name -and $name -ne $Product) {
                        $watch.Stop = $true
                        $watch = $null
                        $Product = $name
                    }
                }
            }

            while ($command) {
                $task = Start-MenuTask -Product $Product -Name $action -Command $command
                try {
                    if ($screen) {
                        $next = Show-LogView -Screen $screen -Title "$action $Product" -Path $task.LogPath -Task $task
                    }
                    else {
                        while (-not $task.Result) { Start-Sleep -Milliseconds 200; Update-MenuTask -Task $task }
                        Get-Content -LiteralPath $task.LogPath | ForEach-Object { Write-MenuText $_ }
                        Write-MenuText "$action $($task.Result)."
                        $next = ''
                    }
                }
                finally {
                    if (-not $task.Result) { $task.Cancellation.Cancel() }
                }
                $watch.Refresh = $true
                if ($next -ne 'Again') { $command = '' }
            }
        }
    }
    finally {
        if ($watch) { $watch.Stop = $true }
        Close-MenuScreen -Screen $screen
    }
    if ($Product -and (Get-RunRecord -Product $Product).State -eq 'running') {
        Write-MenuText "$Product keeps running in the background. Stop it with: Stop-PltfProduct -Product $Product"
    }
}
