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

`build.ps1` installs JBUtils, PSModuleUtils and Pester for the current user when they are missing.

## Use the template

1. Create a repository from this template on GitHub.
2. Rename the modules and command prefix:

   ```powershell
   ./tools/Set-TemplateIdentity.ps1 -Name ContosoTools -Prefix Cto
   ```

3. Replace `config/products/example.psd1` and `examples/` with your products.
4. Add stack providers for your toolchains next to `PlatformTools.Provider.Command`.

## Try the example

```powershell
./init.ps1 -Product example
Start-PltfProduct -Product example
```

`Start-PltfProduct` starts a Postgres container and the two example services, then streams their
output until Ctrl-C. `http://127.0.0.1:3101/` reports what the orders service received from its
dependencies. Stopping removes the container.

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
| `Get-PltfProductStatus` | List the product's running local resources |
| `Stop-PltfProduct` | Remove the product's local resources |

## Develop

```powershell
./build.ps1
```

Builds every module into `out/`, fails on any analyzer finding, and runs all tests. The end-to-end
test needs Docker and is skipped without it. CI runs the same script on Linux, Windows and macOS.

## License

[MIT](LICENSE)
