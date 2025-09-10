defmodule ElixirPhoenixSimpleWeb.Router do
  use ElixirPhoenixSimpleWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {ElixirPhoenixSimpleWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/", ElixirPhoenixSimpleWeb do
    pipe_through :browser

    live "/", DictionaryLive, :index
    live "/dictionary", DictionaryLive, :index
  end

  # Admin routes
  scope "/admin", ElixirPhoenixSimpleWeb do
    pipe_through :browser

    live "/login", AdminLoginLive, :index
    live "/letters", AdminLettersLive, :index
  end

  # Other scopes may use custom stacks.
  # scope "/api", ElixirPhoenixSimpleWeb do
  #   pipe_through :api
  # end
end
