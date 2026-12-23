# Agent instructions

## Boundaries

These keep each decision with the people who own it. Changing one needs the repository owner's approval.

- Services, how they run and what they depend on are declared in product configuration. Never hardcode a
  product, service or environment in a module.
- Each repository keeps its own build. A stack provider calls the tools a service already uses. Never
  require a service to change its build to suit these commands.
- Provisioning and Terraform stay in the product's infrastructure repository. Cloud modules only read
  existing values.
- Secrets exist only in memory and in a running service's environment. Never write one to a file, a log,
  the run record or the remembered menu choices.
- The menu only calls public commands. Anything it can do must also work from a script.
- CI sets versions. Never edit a `ModuleVersion` or create a version tag.

Before you propose a change, check whether it moves a decision away from its owner, or adds a registry,
state file or setting where a convention would do. If it does, ask the owner about the underlying need
instead of presenting the change as the plan.

## Read before changing

Each document holds the rules for its topic. Link to it instead of copying from it.

| Before changing | Read |
| --- | --- |
| Product configuration, bindings, profiles or extension modules | [Design](docs/design.md) |
| Background runs, the state directory or the menu | [Background runs and the menu](docs/design.md#background-runs-and-the-menu) |
| A version or the release job | [Releases](docs/releases.md) |
| Commands or setup steps that people follow | [README](README.md) |

If a document disagrees with this file, follow this file and report the difference.

## Operating a product

- Check first: `pwsh -NoProfile -File ./init.ps1 -Product <name> -Check -AsJson` writes one JSON report.
  Exit code 0 means ready, 2 means the report lists something to do, and 1 means an error.
- Prepare with `./init.ps1 -Product <name>`. Run it again after pulling changes.
- Preview a run with `Start-PltfProduct -Product <name> -WhatIf -AsJson`. `Initialize-PltfWorkspace` and
  `Invoke-PltfBuild` also accept `-WhatIf`.
- Start with `Start-PltfProduct -Product <name> -Background`, which returns once the services are up. Use
  `Get-PltfProductStatus -AsJson` and `Get-PltfLog` to follow it, and `Stop-PltfProduct` when you are
  finished. Do not stop a run you did not start.
- Do not open the menu. It is for people.
- Cloud sign-in needs the user. When a run reports no AWS or Azure session, give the user the sign-in
  command it printed and wait. Do not ask for keys or tokens.
- Never print resolved values such as connection strings. Services can print them, so check a log before
  you share it.

## Changing the template

- Follow the layout in [docs/design.md](docs/design.md). Each module keeps `src/Public`,
  `src/Private` and `tests`. A new stack, local resource or cloud is a new module that declares its
  `PrivateData` key; there is no registry to update.
- Put helpers that are useful outside this repository in JBUtils or PSModuleUtils.
- Use the literal module name and `Pltf` prefix in source. `tools/Set-TemplateIdentity.ps1` renames
  them; do not hand-edit a rename.
- Run `./build.ps1` before committing. It must finish with no analyzer findings and no failed tests.
- Mock CLI calls (`Invoke-Docker`, `Invoke-NativeProtocol`) in module tests. Only `tests/` may need
  Docker.
- Keep `docs/`, `README.md` and this file in step with behavior changes.
