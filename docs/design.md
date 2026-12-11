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
- **Component**: something a product needs at runtime. A service built from a repository, or a
  resource such as a database, queue or storage account. Components declare what they depend on.
- **Binding**: how a component is provided in one mode. `local` runs it on the developer's machine:
  a service from source, a resource as a container or emulator. `cloud` uses an existing instance in
  a cloud environment and resolves its endpoint and secrets.
- **Profile**: a choice of binding per component, for example `local` (everything local), `hybrid`
  (one service from source, everything else from `dev`) or `ci`. A profile can be overridden per run:
  `Start-PltfProduct -Product shop -Profile hybrid -Local orders`.

The orchestrator orders components by dependency, starts the local ones, resolves the cloud ones and
passes each running service the connection values for its dependencies through its environment.
Values are resolved at start, held in memory and never written to disk.

## Example product config

```powershell
@{
    Repositories = @{
        orders = @{ Url = 'https://example.com/orders.git' }
        infra  = @{ Url = 'https://example.com/infra.git' }
    }
    Components   = @{
        orders   = @{
            Repository = 'orders'
            Stack      = 'command'
            DependsOn  = @('ordersDb')
            Bindings   = @{
                local = @{ Run = 'npm start'; Port = 3000 }
                cloud = @{ Cloud = 'aws'; Endpoint = @{ Parameter = '/{environment}/orders/url' } }
            }
        }
        ordersDb = @{
            Kind     = 'postgres'
            Bindings = @{
                local = @{ Image = 'postgres:16-alpine' }
                cloud = @{ Cloud = 'azure'; Secret = @{ Vault = 'kv-{environment}'; Name = 'orders-db' } }
            }
            Provides = @('DATABASE_URL')
        }
    }
    Profiles     = @{
        local  = @{ Default = 'local' }
        hybrid = @{ Default = 'cloud'; Environment = 'dev'; Local = @('orders') }
    }
}
```

## Layout

```text
init.ps1                        Bootstrap: prerequisites, dependencies, workspace preparation
build.ps1, test.ps1             Build, analyze and test every module; test.ps1 is the CI entry point
PlatformTools/                  Entry module: product, build, test and run commands
PlatformTools.Core/             Config, profile and binding resolution, dependency order, plan/apply
PlatformTools.Build/            Builds this repository's modules and bootstraps build dependencies
PlatformTools.Provider.Command/ Example stack provider: runs commands from component config
PlatformTools.Local.Docker/     Local resource binding: containers for databases, queues, emulators
PlatformTools.Aws/              AWS binding: SSO sign-in, Parameter Store and Secrets Manager lookups
PlatformTools.Azure/            Azure binding: Entra sign-in, App Configuration and Key Vault lookups
config/products/example.psd1    Example product: two services and a database, all bindings shown
template.psd1                   Template identity: module name and command prefix
tools/Set-TemplateIdentity.ps1  Applies template.psd1 to a copy
docs/, AGENTS.md, CLAUDE.md     Developer workflow and agent instructions
.github/workflows/ci.yml        CI through thisjustin816/reusable-workflows
```

Each module keeps the `src/Public`, `src/Private` and `tests` layout that `Build-PSModule` from
PSModuleUtils expects. `build.ps1` calls it once per module.

## Extension points

Each extension is a module found through its manifest. There is no registry to maintain.

| Kind | Module name | Manifest key | Implements |
| --- | --- | --- | --- |
| Stack provider | `PlatformTools.Provider.<Name>` | `PlatformToolsProvider.Stack` | build, test, run a service from source |
| Local binding | `PlatformTools.Local.<Name>` | `PlatformToolsLocal.Kinds` | start, check, stop a local resource |
| Cloud binding | `PlatformTools.<Cloud>` | `PlatformToolsCloud.Name` | sign in, resolve endpoint and secret values |

Each kind has a short fixed set of functions, called module-qualified, so modules of the same kind
share function names. Adding a stack, emulator or cloud means adding one module.

The cloud modules resolve existing resources only. Provisioning stays with each product's
infrastructure repository and its own review process, because teams run Terraform in different ways
and Terraform already owns state, locking and plan review. Infrastructure publishes the endpoints
and secret names that services need to the cloud's parameter or configuration store, and cloud
bindings read them from there. The template never reads Terraform state. A local-only step, such as
preparing an emulator, is a Command step like any other.

Local bindings use Docker. A copy that needs an emulator installed directly adds a local binding
module for it.

## Commands

The entry module exposes verbs: `Initialize-PltfWorkspace`, `Invoke-PltfBuild`, `Invoke-PltfTest`,
`Start-PltfProduct`, `Get-PltfProductStatus`, `Stop-PltfProduct`. Every command:

- supports `-WhatIf` and returns the plan it would run, so agents preview before acting;
- returns objects, with `-AsJson` for agents and CI;
- runs native tools through `Invoke-NativeCommand` from JBUtils, with an exact child environment.

## Command prefix

Function files use plain nouns (`Invoke-Build`). Each manifest sets `DefaultCommandPrefix` from
`template.psd1`, so the exported command is `Invoke-PltfBuild` with the default `Pt` prefix. Changing
the prefix is a one-value edit followed by `tools/Set-TemplateIdentity.ps1`, which also renames the
`PlatformTools` module prefix in paths, manifests and docs. Calls between modules use the prefixed
names, and the same script rewrites them.

## Dependencies

- JBUtils: native command execution, environment isolation, module installation.
- PSModuleUtils: module build, analyzer and test runs.
- reusable-workflows: the PowerShell CI workflow.
- AWS.Tools and Az modules, installed only when a product uses that cloud.

## Testing

Unit tests cover config, profile resolution and dependency order on every platform. CI runs the
example product's `local` profile end to end with the Command provider and a Docker database. Cloud
modules are tested against mocked cloud commands; live checks are host-integration tests a copy runs
against its own accounts.

## Not in scope

Cloud deployment and image publishing, toolchain providers beyond the example, managed background
runs and a product catalog service. Each is added in a copy when a team needs it.
