defmodule ElixirPhoenixSimple.Application do
  # See https://hexdocs.pm/elixir/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    # Run database setup before starting the application
    ElixirPhoenixSimple.DbSetup.setup()
    
    children = [
      ElixirPhoenixSimpleWeb.Telemetry,
      {DNSCluster, query: Application.get_env(:elixir_phoenix_simple, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: ElixirPhoenixSimple.PubSub},
      # Start a worker by calling: ElixirPhoenixSimple.Worker.start_link(arg)
      # {ElixirPhoenixSimple.Worker, arg},
      # Start to serve requests, typically the last entry
      ElixirPhoenixSimpleWeb.Endpoint
    ]

    # See https://hexdocs.pm/elixir/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: ElixirPhoenixSimple.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    ElixirPhoenixSimpleWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
