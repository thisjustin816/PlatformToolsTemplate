# PlatformToolsTemplate

A starting point for a team's platform tooling: one set of PowerShell commands that prepares a
product's repositories, builds and tests its services, and runs any mix of them locally or against a
cloud environment. Developers, CI and coding agents all use the same commands.

A product is described in a configuration file as services, resources such as databases, and how each
is provided locally or from AWS or Azure. Profiles pick a mix, for example one service from source
with everything else from `dev`.

See [docs/design.md](docs/design.md) for the model and extension points.

## Requirements

- PowerShell 7.4 or newer on Windows, macOS or Linux
- Git
- Docker, for local resources
- The `aws` or `az` CLI, for products that use that cloud

`build.ps1` installs JBUtils, PSModuleUtils, PwshSpectreConsole and Pester for the current user when they
are missing.

## Use the template

1. Create a repository from this template on GitHub.
2. Rename the modules and command prefix:

   ```powershell
   ./tools/Set-TemplateIdentity.ps1 -Name ContosoTools -Prefix Cto
   ```

3. Replace `config/products/example.psd1` and `examples/` with your products.
4. Add stack providers for your toolchains next to `PlatformTools.Provider.Command`.
5. To give the menu your colors, set `PrimaryColor` and `SecondaryColor` in
   `modules/PlatformTools/src/PlatformTools.psd1`.

## Try the example

```powershell
./init.ps1 -Product example
Start-PltfProduct -Product example
```

`init.ps1` also reports whether this machine has what the product needs. `Start-PltfProduct` starts a
Postgres container and the two example services, then streams their output until Ctrl-C.
`http://127.0.0.1:3101/` reports what the orders service received from its dependencies. Stopping removes
the container.

Or open the menu, which starts services in the background, shows their state and logs, and runs builds
and tests:

```powershell
./menu.ps1
```

It opens the last product used with its last profile. Services keep running after you quit the menu or
close the terminal.

Preview any run without starting it:

```powershell
Start-PltfProduct -Product example -ProfileName hybrid -WhatIf -AsJson
```

## Commands

| Command | Purpose |
| --- | --- |
| `Initialize-PltfWorkspace` | Clone the product's missing repositories |
| `Invoke-PltfBuild`, `Invoke-PltfTest` | Build or test services through their stack providers |
| `Start-PltfProduct` | Run the product with a profile, `-Local` and `-Cloud` overrides |
| `Start-PltfProduct -Background` | Run it in the background, so it outlives the terminal |
| `Get-PltfProductStatus` | List background services and local resources |
| `Get-PltfLog` | Show or follow the log of a background run or one of its services |
| `Stop-PltfProduct` | Stop the background run and remove the product's local resources |
| `Get-PltfSetupStatus` | Report missing repositories and programs without changing anything |
| `Show-PltfMenu` | Open the menu |

## Develop

```powershell
./build.ps1
```

Builds every module into `out/`, fails on any analyzer finding, and runs all tests. The end-to-end
test with a database needs Docker and is skipped without it. CI runs the same script on Linux, Windows
and macOS, then sets the version and releases each change merged to `main`; see
[docs/releases.md](docs/releases.md).

## License

[MIT](LICENSE)
