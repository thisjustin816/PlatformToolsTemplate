@{
    # Where Initialize-PltfWorkspace clones repositories that have a Url.
    Workspace    = '~/src/example'

    # Each repository has a Url to clone or a Path relative to the config directory.
    Repositories = @{
        orders  = @{ Path = '../examples/orders' }
        catalog = @{ Path = '../examples/catalog' }
    }

    # Settings each cloud module reads. Values can use {environment}.
    Clouds       = @{
        aws   = @{ Region = 'us-west-2'; Profile = 'example-{environment}' }
        azure = @{
            Subscription     = 'example-{environment}'
            KeyVault         = 'kv-example-{environment}'
            AppConfiguration = 'appcs-example-{environment}'
        }
    }

    Components   = @{
        catalog  = @{
            Kind       = 'service'
            Repository = 'catalog'
            Stack      = 'command'
            Build      = @('pwsh', '-NoProfile', '-File', './check.ps1')
            Test       = @('pwsh', '-NoProfile', '-File', './check.ps1')
            Bindings   = @{
                local = @{
                    Run         = @('pwsh', '-NoProfile', '-File', './service.ps1')
                    Port        = 3102
                    Environment = @{ PORT = '3102' }
                    Provides    = @{ CATALOG_URL = 'http://127.0.0.1:3102/' }
                }
                cloud = @{
                    Using    = 'azure'
                    Provides = @{ CATALOG_URL = @{ Setting = 'catalog-url' } }
                }
            }
        }
        orders   = @{
            Kind       = 'service'
            Repository = 'orders'
            Stack      = 'command'
            DependsOn  = @('ordersDb', 'catalog')
            Build      = @('pwsh', '-NoProfile', '-File', './check.ps1')
            Test       = @('pwsh', '-NoProfile', '-File', './check.ps1')
            Bindings   = @{
                local = @{
                    Run         = @('pwsh', '-NoProfile', '-File', './service.ps1')
                    Port        = 3101
                    Environment = @{ PORT = '3101' }
                    Provides    = @{ ORDERS_URL = 'http://127.0.0.1:3101/' }
                }
                cloud = @{
                    Using    = 'aws'
                    Provides = @{ ORDERS_URL = @{ Parameter = '/{environment}/orders/url' } }
                }
            }
        }
        ordersDb = @{
            Kind     = 'resource'
            Bindings = @{
                local = @{
                    Using       = 'docker'
                    Image       = 'postgres:16-alpine'
                    Port        = 5432
                    # A throwaway password for a container that listens on loopback only.
                    Environment = @{ POSTGRES_PASSWORD = 'local-only'; POSTGRES_DB = 'orders' }
                    Ready       = @('pg_isready', '-U', 'postgres', '-d', 'orders')
                    Provides    = @{ DATABASE_URL = 'postgres://postgres:local-only@127.0.0.1:{port}/orders' }
                }
                cloud = @{
                    Using    = 'aws'
                    Provides = @{ DATABASE_URL = @{ Secret = '{environment}/orders/database-url' } }
                }
            }
        }
    }

    Profiles     = @{
        local  = @{ Default = 'local' }
        hybrid = @{ Default = 'cloud'; Environment = 'dev'; Local = @('orders') }
    }
}
