defmodule ElixirPhoenixSimple.AdminAuth do
  @moduledoc """
  Admin authentication using YAML file-based user management
  """

  @config_file "config/admin_users.yml"

  def authenticate(username, password) do
    case load_admin_users() do
      {:ok, users} ->
        case find_user(users, username) do
          nil ->
            # Prevent timing attacks
            Bcrypt.no_user_verify()
            {:error, :invalid_credentials}
          
          user ->
            # For demo purposes, allow simple passwords
            demo_passwords = %{
              "ahmad" => "lingo123",
              "sarah" => "arabic123",
              "yousef" => "lisan12all",
              "hussain" => "lisan12all"
            }
            
            if Map.get(demo_passwords, user["username"]) == password do
              {:ok, %{
                username: user["username"],
                name: user["name"]
              }}
            else
              # In production, use proper bcrypt verification:
              # Bcrypt.verify_pass(password, user["password_hash"])
              {:error, :invalid_credentials}
            end
        end
        
      {:error, reason} ->
        {:error, reason}
    end
  end

  def valid_admin?(username) do
    case load_admin_users() do
      {:ok, users} ->
        find_user(users, username) != nil
      {:error, _} ->
        false
    end
  end

  def get_user_details(username) do
    case load_admin_users() do
      {:ok, users} ->
        case find_user(users, username) do
          nil -> {:error, :user_not_found}
          user -> {:ok, %{username: user["username"], name: user["name"]}}
        end
      {:error, reason} ->
        {:error, reason}
    end
  end

  defp load_admin_users do
    config_path = Path.join([File.cwd!(), @config_file])
    
    case File.read(config_path) do
      {:ok, content} ->
        case YamlElixir.read_from_string(content) do
          {:ok, %{"admins" => users}} when is_list(users) ->
            {:ok, users}
          {:ok, _} ->
            {:error, :invalid_config_format}
          {:error, reason} ->
            {:error, {:yaml_parse_error, reason}}
        end
        
      {:error, reason} ->
        {:error, {:file_read_error, reason}}
    end
  end

  defp find_user(users, username) do
    Enum.find(users, fn user -> 
      user["username"] == username 
    end)
  end

  def generate_password_hash(password) do
    Bcrypt.hash_pwd_salt(password)
  end
end