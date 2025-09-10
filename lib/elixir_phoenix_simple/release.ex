defmodule ElixirPhoenixSimple.Release do
  @moduledoc """
  Used for executing DB release tasks when run in production without Mix
  installed.
  """
  @app :elixir_phoenix_simple

  def migrate do
    load_app()
    # Since we're using SQLite, no migrations needed
    # The database file is already included in the Docker image
    IO.puts("SQLite database ready")
  end

  defp load_app do
    Application.load(@app)
  end
end