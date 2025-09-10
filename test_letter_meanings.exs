# Simple test script to verify letter meanings functionality

# Test the letter meanings lookup
letter = "ا"
IO.puts("Testing letter meanings for: #{letter}")

case ElixirPhoenixSimple.LetterMeanings.get_letter_meanings(letter) do
  {:ok, meanings} ->
    IO.puts("Found meanings: #{inspect(meanings)}")
  error ->
    IO.puts("Error: #{inspect(error)}")
end

# Test parsing a sample letters string like what comes from database
letters_str = "ا,ل,ق,س,م"
IO.puts("\nTesting parsing letters string: #{letters_str}")

letters = letters_str
          |> String.trim()
          |> String.split(",")
          |> Enum.map(&String.trim/1)
          |> Enum.reject(&(&1 == ""))
          |> Enum.uniq()

IO.puts("Parsed letters: #{inspect(letters)}")

meanings_map = letters
               |> Enum.map(fn letter ->
                 case ElixirPhoenixSimple.LetterMeanings.get_letter_meanings(letter) do
                   {:ok, [_|_] = meanings} ->
                     {letter, Enum.join(meanings, "، ")}
                   result ->
                     IO.puts("No meanings for #{letter}: #{inspect(result)}")
                     nil
                 end
               end)
               |> Enum.reject(&is_nil/1)

IO.puts("Final meanings map: #{inspect(meanings_map)}")