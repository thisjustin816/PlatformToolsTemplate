# PlatformToolsTemplate design

## Problem and scope

A product is several microservice repositories plus infrastructure. Developers, CI and coding agents
need one way to bring up any mix of it: some services running from source, others used from a cloud
environment, with databases and queues either local or in the cloud. Each new team rebuilds that
orchestration from scratch.

This template provides that orchestration and the skeleton around it: workspace setup across
repositories, build, test and run commands, interchangeable local and cloud components, AWS and Azure
modules, module build and CI, and agent instructions. It ships small examples of each extension
point. Toolchain providers beyond the example and cloud deployment are added in each copy.

## Model

- **Product**: a named set of repositories (services and infrastructure) and the components they
  define, declared in `config/products/<product>.psd1`.
- **Component**: something a product needs at runtime, with `Kind` `service` (built from a
  repository by a stack provider) or `resource` (a database, queue or storage account). Components
  declare what they depend on.
- **Binding**: how a component is provided in one mode. `local` runs it on the developer's machine:
  a service from source, a resource as a container. `cloud` uses an existing instance in a cloud
  environment and resolves the values it provides, such as an endpoint or a connection string.
- **Profile**: a choice of binding per component, for example `local` (everything local) or `hybrid`
  (one service from source, everything else from `dev`). A run can override it:
  `Start-PltfProduct -Product example -ProfileName hybrid -Local catalog`.

The orchestrator orders components by dependency, starts the local ones, resolves the cloud ones and
passes each local service the values its dependencies provide through its environment. Values are
resolved at start, held in memory and never written to disk.

## Product configuration

[config/products/example.psd1](../config/products/example.psd1) is the reference. In short:

- `Repositories` maps names to a `Url` to clone or a `Path` relative to the configuration directory.
- `Components` hold `Kind`, `Repository` and `Stack` for services, `DependsOn`, and `Bindings`.
- A local service binding has `Run`, an optional `Port` to wait for, `Environment` and `Provides`.
- A local resource binding has `Using` (such as `docker`), then what that module reads: for Docker,
  `Image`, `Port`, `Environment`, `Ready` and `Provides`, where `{host}` and `{port}` are the
  published loopback address.
- A cloud binding has `Using` (`aws` or `azure`) and `Provides`. Each value is a literal string or a
  reference such as `@{ Parameter = '/{environment}/orders/url' }` that the cloud module resolves.
- `Clouds` holds per-cloud settings, such as an AWS profile or an Azure Key Vault name.
- `Profiles` hold `Default`, `Environment`, `Local` and `Cloud`.
- `PassThrough` names further variables copied from the caller into every local service.

Strings can use `{environment}` and `{product}`. An unknown placeholder is an error.

## Layout

```text
init.ps1                        Builds the modules, prepares a product's workspace and checks the machine
menu.ps1                        Opens the menu for the last product used
build.ps1                       Installs build dependencies, builds, analyzes and tests every module
modules/PlatformTools/          Entry module: workspace, build, test and run commands
modules/PlatformTools.Core/     Configuration, validation, run plans, placeholders, child environments
modules/PlatformTools.Provider.Command/  Example stack provider: runs commands from the config
modules/PlatformTools.Local.Docker/      Local resource binding: containers for databases and queues
modules/PlatformTools.Aws/      AWS binding: session check, Parameter Store and Secrets Manager
modules/PlatformTools.Azure/    Azure binding: session check, App Configuration and Key Vault
config/products/example.psd1    Example product: two services and a database, all bindings shown
examples/                       The example product's services
tests/                          End-to-end and template identity tests
template.psd1                   Template identity and release line
tools/Set-TemplateIdentity.ps1  Renames the identity throughout a copy
tools/Get-ReleaseVersion.ps1    Works out the version CI gives a commit
.github/workflows/ci.yml        Runs build.ps1 on Linux, Windows and macOS, then releases main
```

Each module keeps the `src/Public`, `src/Private` and `tests` layout that `Build-PSModule` from
PSModuleUtils expects. `build.ps1` builds them in dependency order into `out/`, fails on any analyzer
finding, then runs each module's tests and the tests in `tests/`.

## Extension points

Each extension is a module found through its manifest's `PrivateData`. There is no registry to
maintain.

| Kind | Module name | Manifest key | Functions |
| --- | --- | --- | --- |
| Stack provider | `PlatformTools.Provider.<Name>` | `PlatformToolsProvider.Stack` | `Get-RequirementStatus`, `Invoke-ProviderBuild`, `Invoke-ProviderTest`, `Get-ProviderRunCommand` |
| Local binding | `PlatformTools.Local.<Name>` | `PlatformToolsLocal.Name` | `Get-RequirementStatus`, `Start-LocalResource`, `Get-LocalResourceStatus`, `Stop-LocalResource` |
| Cloud binding | `PlatformTools.<Cloud>` | `PlatformToolsCloud.Name` | `Get-RequirementStatus`, `Assert-CloudSession`, `Resolve-CloudValue` |

Modules of the same kind share function names and are called module-qualified. Adding a stack,
emulator or cloud means adding one module.

A stack provider describes the run command; the entry module starts it, gives it its environment,
streams its output and stops it. That keeps process handling in one place.

The cloud modules resolve existing resources only. Provisioning stays with each product's
infrastructure repository and its own review process, because teams run Terraform in different ways
and Terraform already owns state, locking and plan review. Infrastructure publishes the endpoints
and secret names that services need to the cloud's parameter or configuration store, and cloud
bindings read them from there. The template never reads Terraform state. Cloud modules call the
`aws` and `az` CLIs, so they need no PowerShell cloud modules and sign-in stays with the CLI.

## Commands

The main commands of the entry module are `Initialize-PltfWorkspace`, `Invoke-PltfBuild`,
`Invoke-PltfTest`, `Start-PltfProduct`, `Get-PltfProductStatus` and `Stop-PltfProduct`.
`Get-PltfSetupStatus` reports whether a machine is ready, `Get-PltfLog` shows a background run's logs and
`Show-PltfMenu` opens the menu.

- Commands that change something support `-WhatIf`. `Start-PltfProduct -WhatIf` returns the run plan,
  with `-AsJson` for agents and CI.
- Commands return objects. Service output and progress go to the information stream.
- Native tools run through `Invoke-NativeCommand` and `Invoke-NativeProtocol` from JBUtils. A local
  service gets an exact environment: the operating system variables it needs, `PassThrough` names and
  its dependency values. Other variables in the caller, such as credentials, stay out.
- `Start-PltfProduct` without `-Background` runs until Ctrl-C, cancellation or a service exit, then stops
  its services and removes the containers it started. `-KeepResources` leaves containers for the next
  run, and `Stop-PltfProduct` removes them.

## Background runs and the menu

`Start-PltfProduct -Background` starts a separate PowerShell process, the host, which works through the
same plan as a foreground run and outlives the terminal. One background run per product can be active.
The host resolves cloud values itself, so none are passed to it or written down.
On Windows, a terminal or CI agent can hold its processes in a job that they cannot leave. A background
start fails there with that explanation, because the services would stop with the terminal.

Runs and the menu keep files in the user's local application data directory, or in
`PLATFORMTOOLS_STATE` when it is set:

```text
menu.json               Last product, and each product's profile, workspace and build target
<product>/run.json      The background run's request, host process and service states
<product>/logs/         run.log and one log per service, replaced by the next background run
<product>/history/      Output of the last 20 actions started from the menu
```

The host is identified by its process ID and start time, so a record left by a crash or restart shows as
`exited`. `Stop-PltfProduct` stops the host with everything it started, then removes the product's local
resources.

The menu draws on the terminal's alternate screen. `Format-MenuFrame` lays out a view with
[PwshSpectreConsole](https://pwshspectreconsole.com) and returns rows that fit the window, and
`Get-FrameUpdate` writes only the rows that changed, because Spectre Console's live display writes them
all. Both are plain functions of their input, which is how the tests cover them. Set the menu's
`PrimaryColor` and `SecondaryColor` in `PrivateData.PlatformToolsMenu` of `PlatformTools.psd1`; when they
are empty it uses PwshSpectreConsole's defaults. `NO_COLOR` turns colors off.

Status is read by a thread job, so a slow Docker never blocks a key. Actions run in their own process
with their output in a log. Where the terminal cannot redraw in place, the same choices are offered as
numbered prompts.

## Setup checks

`Get-PltfSetupStatus` checks the product's repositories and asks each extension it uses for
`Get-RequirementStatus`. `init.ps1 -AsJson` writes that report as its only output and exits with 0 when
ready, 2 when something needs doing and 1 on an error. Cloud CLIs are reported as not required.

## Identity

`template.psd1` holds the module name (`PlatformTools`) and the command noun prefix (`Pltf`). Source
uses them literally, so the code reads as it runs. `tools/Set-TemplateIdentity.ps1 -Name ContosoTools
-Prefix Cto` rewrites both in file contents and names, including the upper- and lower-case forms of
the name used in environment variables and labels, then records the new identity. It can run again
later.

## Dependencies

- JBUtils: native command execution, environment isolation and detached processes.
- PwshSpectreConsole: menu layout and colors. Only the menu loads it.
- PSModuleUtils: module build, analyzer and test runs.
- Pester for tests, Docker for local resources, and the `aws` or `az` CLI when a product uses that
  cloud.

## Testing

Module tests cover configuration, run plans, placeholders, environments and each extension, with
cloud and Docker CLI calls mocked. The end-to-end test runs the example product's `local` profile
with the Command provider and a Docker database, and skips when Docker is unavailable. A second one
starts a service in the background from one process and stops it from another, without Docker. CI runs every
test on Linux, Windows and macOS; only the Linux runner has Docker. Live cloud checks are left to
each copy, against its own accounts.

## Not in scope

Cloud deployment and image publishing, toolchain providers beyond the example and a product catalog
service. Each is added in a copy when a team needs it.
