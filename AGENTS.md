# Agent instructions

## Operating a product

- Build and load the commands with `./init.ps1 -Product <name>`. It builds into `out/` and prepares
  the workspace; run it again after pulling changes.
- Preview before acting: `Start-PltfProduct -Product <name> -WhatIf -AsJson` returns the run plan
  without starting anything. `Initialize-PltfWorkspace` and `Invoke-PltfBuild` also accept `-WhatIf`.
- `Start-PltfProduct` runs until stopped. Run it in a background job or terminal you can stop, and
  stop it when finished. `Stop-PltfProduct` removes containers left by an interrupted run.
- Cloud sign-in needs the user. When a run reports no AWS or Azure session, give the user the sign-in
  command it printed and wait. Do not ask for keys or tokens.
- Resolved values, such as connection strings, exist only in the running services' environments.
  Never print, log or write them to files.

## Changing the template

- Follow the layout in [docs/design.md](docs/design.md). Each module keeps `src/Public`,
  `src/Private` and `tests`. A new stack, local resource or cloud is a new module that declares its
  `PrivateData` key; there is no registry to update.
- Use the literal module name and `Pltf` prefix in source. `tools/Set-TemplateIdentity.ps1` renames
  them; do not hand-edit a rename.
- Run `./build.ps1` before committing. It must finish with no analyzer findings and no failed tests.
- Mock CLI calls (`Invoke-Docker`, `Invoke-NativeProtocol`) in module tests. Only `tests/` may need
  Docker.
- Keep `docs/design.md`, `README.md` and this file in step with behavior changes.
