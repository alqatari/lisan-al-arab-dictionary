# Test admin authentication

IO.puts("Testing admin authentication...")

# Test all credentials
credentials = [
  {"ahmad", "lingo123"},
  {"sarah", "arabic123"},
  {"yousef", "lisan12all"},
  {"hussain", "lisan12all"}
]

for {username, password} <- credentials do
  IO.puts("\nTesting #{username} with password #{password}")
  
  case ElixirPhoenixSimple.AdminAuth.authenticate(username, password) do
    {:ok, user} ->
      IO.puts("✅ SUCCESS: #{inspect(user)}")
    {:error, reason} ->
      IO.puts("❌ FAILED: #{inspect(reason)}")
  end
end

# Test invalid credentials
IO.puts("\nTesting invalid credentials:")
case ElixirPhoenixSimple.AdminAuth.authenticate("invalid", "wrong") do
  {:ok, user} ->
    IO.puts("⚠️  UNEXPECTED SUCCESS: #{inspect(user)}")
  {:error, reason} ->
    IO.puts("✅ CORRECTLY FAILED: #{inspect(reason)}")
end