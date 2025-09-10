defmodule ElixirPhoenixSimple.ArabicRootExtractor do
  @moduledoc """
  Extracts Arabic roots from words using pattern-based morphological analysis.
  """

  # Common Arabic prefixes (سوابق)
  @prefixes ["ال", "و", "ف", "ب", "ك", "ل", "لل", "وال", "فال", "بال", "كال", "ولل", "فلل", "بلل", "كلل"]
  
  # Common Arabic suffixes (لواحق)
  @suffixes ["ة", "ه", "ها", "هم", "هن", "ك", "كم", "كن", "ي", "ين", "ون", "ان", "ات", "وا", "تم", "تن", "ت", "نا", "ني", "وه", "ها", "هما"]
  
  # Weak letters that might be added or dropped
  @weak_letters ["ا", "و", "ي", "ى", "ء", "ئ", "ؤ"]

  @doc """
  Attempts to extract the root from an Arabic word.
  Returns a list of possible roots, ordered by likelihood.
  """
  def extract_root(word) when is_binary(word) do
    word = String.trim(word)
    
    # Start with the original word
    candidates = [word]
    
    # Remove common prefixes and suffixes
    stripped = word
    |> remove_prefixes()
    |> remove_suffixes()
    
    candidates = if stripped != word, do: [stripped | candidates], else: candidates
    
    # Try to extract trilateral root (most common)
    trilateral_roots = extract_trilateral_root(stripped)
    candidates = trilateral_roots ++ candidates
    
    # Try to extract quadrilateral root
    quadrilateral_roots = extract_quadrilateral_root(stripped)
    candidates = quadrilateral_roots ++ candidates
    
    # Generate variations by removing weak letters
    weak_removed = remove_weak_letters(stripped)
    candidates = if weak_removed != stripped, do: [weak_removed | candidates], else: candidates
    
    # Also try the original word with just prefix removal
    prefix_only = remove_prefixes(word)
    candidates = if prefix_only != word, do: [prefix_only | candidates], else: candidates
    
    # Also try the original word with just suffix removal  
    suffix_only = remove_suffixes(word)
    candidates = if suffix_only != word, do: [suffix_only | candidates], else: candidates
    
    candidates
    |> Enum.uniq()
    |> Enum.filter(&(String.length(&1) >= 2))
  end
  
  defp remove_prefixes(word) do
    Enum.reduce(@prefixes, word, fn prefix, acc ->
      if String.starts_with?(acc, prefix) and String.length(acc) > String.length(prefix) + 1 do
        String.slice(acc, String.length(prefix)..-1//1)
      else
        acc
      end
    end)
  end
  
  defp remove_suffixes(word) do
    Enum.reduce(@suffixes, word, fn suffix, acc ->
      if String.ends_with?(acc, suffix) and String.length(acc) > String.length(suffix) + 1 do
        String.slice(acc, 0, String.length(acc) - String.length(suffix))
      else
        acc
      end
    end)
  end
  
  defp remove_weak_letters(word) do
    # Remove weak letters from middle positions
    chars = String.graphemes(word)
    
    if length(chars) > 3 do
      chars
      |> Enum.with_index()
      |> Enum.reject(fn {char, idx} ->
        idx > 0 and idx < length(chars) - 1 and char in @weak_letters
      end)
      |> Enum.map(&elem(&1, 0))
      |> Enum.join()
    else
      word
    end
  end
  
  defp extract_trilateral_root(word) do
    chars = String.graphemes(word)
    
    case length(chars) do
      3 -> [word]  # Already trilateral
      4 ->
        # Try removing each character to get trilateral root
        [
          Enum.join([Enum.at(chars, 0), Enum.at(chars, 1), Enum.at(chars, 2)]),
          Enum.join([Enum.at(chars, 0), Enum.at(chars, 1), Enum.at(chars, 3)]),
          Enum.join([Enum.at(chars, 0), Enum.at(chars, 2), Enum.at(chars, 3)]),
          Enum.join([Enum.at(chars, 1), Enum.at(chars, 2), Enum.at(chars, 3)])
        ]
      5 ->
        # For 5-letter words, try different combinations
        [
          Enum.join([Enum.at(chars, 0), Enum.at(chars, 2), Enum.at(chars, 4)]),
          Enum.join([Enum.at(chars, 0), Enum.at(chars, 1), Enum.at(chars, 3)]),
          Enum.join([Enum.at(chars, 0), Enum.at(chars, 2), Enum.at(chars, 3)]),
          Enum.join([Enum.at(chars, 1), Enum.at(chars, 2), Enum.at(chars, 4)]),
          Enum.join([Enum.at(chars, 1), Enum.at(chars, 3), Enum.at(chars, 4)])
        ]
      6 ->
        # For 6-letter words (like سنحنح), extract س ن ح
        [
          Enum.join([Enum.at(chars, 0), Enum.at(chars, 1), Enum.at(chars, 2)]),
          Enum.join([Enum.at(chars, 0), Enum.at(chars, 2), Enum.at(chars, 4)]),
          Enum.join([Enum.at(chars, 1), Enum.at(chars, 3), Enum.at(chars, 5)])
        ]
      _ -> []
    end
    |> Enum.filter(&(String.length(&1) == 3))
    |> Enum.uniq()
  end
  
  defp extract_quadrilateral_root(word) do
    chars = String.graphemes(word)
    
    case length(chars) do
      4 -> [word]  # Already quadrilateral
      5 ->
        # Try removing augmentation letters
        [
          Enum.join([Enum.at(chars, 0), Enum.at(chars, 1), Enum.at(chars, 2), Enum.at(chars, 3)]),
          Enum.join([Enum.at(chars, 0), Enum.at(chars, 1), Enum.at(chars, 2), Enum.at(chars, 4)]),
          Enum.join([Enum.at(chars, 0), Enum.at(chars, 1), Enum.at(chars, 3), Enum.at(chars, 4)]),
          Enum.join([Enum.at(chars, 0), Enum.at(chars, 2), Enum.at(chars, 3), Enum.at(chars, 4)]),
          Enum.join([Enum.at(chars, 1), Enum.at(chars, 2), Enum.at(chars, 3), Enum.at(chars, 4)])
        ]
      6 ->
        # For 6-letter words with repetition pattern
        [
          Enum.join([Enum.at(chars, 0), Enum.at(chars, 1), Enum.at(chars, 2), Enum.at(chars, 3)]),
          Enum.join([Enum.at(chars, 0), Enum.at(chars, 1), Enum.at(chars, 3), Enum.at(chars, 4)]),
          Enum.join([Enum.at(chars, 0), Enum.at(chars, 2), Enum.at(chars, 3), Enum.at(chars, 4)])
        ]
      _ -> []
    end
    |> Enum.filter(&(String.length(&1) == 4))
    |> Enum.uniq()
  end
  
  @doc """
  Special handling for specific patterns like سنحنح -> سنح
  """
  def extract_special_patterns(word) do
    cond do
      # Pattern: سنحنح -> سنح (reduplication pattern)
      String.match?(word, ~r/^(..)(.)\2$/) ->
        case Regex.run(~r/^(..)(.)\2$/, word) do
          [_, prefix, repeated] -> [prefix <> repeated]
          _ -> []
        end
        
      # Pattern: فعّل -> فعل (gemination)
      String.contains?(word, "ّ") ->
        [String.replace(word, "ّ", "")]
        
      true -> []
    end
  end
end