defmodule ElixirPhoenixSimpleWeb.DictionaryLive do
  use ElixirPhoenixSimpleWeb, :live_view
  alias ElixirPhoenixSimple.ArabicRootExtractor
  
  def mount(_params, _session, socket) do
    {:ok, 
      socket
      |> assign(:entries, [])
      |> assign(:expanded_entries, MapSet.new())
      |> assign(:theme, "light")
      |> assign(:search_mode, "smart")
      |> assign(:search_status, nil)
      |> assign(:root_suggestions, [])
      |> assign(:original_query, "")
      |> assign(:highlight_term, nil)
      |> assign(:current_query, "")
    }
  end

  def handle_event("search", %{"query" => query}, socket) do
    query = String.trim(query)
    
    {entries, status, suggestions, highlight} = if query != "" do
      case socket.assigns.search_mode do
        "smart" -> smart_search_with_suggestions(query)
        mode -> {search_dictionary(query, mode), nil, [], nil}
      end
    else
      {[], nil, [], nil}
    end
    
    {:noreply, 
      socket
      |> assign(:entries, entries)
      |> assign(:search_status, status)
      |> assign(:root_suggestions, suggestions)
      |> assign(:original_query, query)
      |> assign(:highlight_term, highlight)
      |> assign(:current_query, query)
    }
  end

  def handle_event("toggle_expand", %{"entry-id" => entry_id}, socket) do
    entry_id = String.to_integer(entry_id)
    expanded = socket.assigns.expanded_entries
    
    new_expanded = if MapSet.member?(expanded, entry_id) do
      MapSet.delete(expanded, entry_id)
    else
      MapSet.put(expanded, entry_id)
    end
    
    {:noreply, assign(socket, :expanded_entries, new_expanded)}
  end

  def handle_event("toggle_theme", _params, socket) do
    new_theme = if socket.assigns.theme == "light", do: "dark", else: "light"
    {:noreply, assign(socket, :theme, new_theme)}
  end

  def handle_event("toggle_search_mode", _params, socket) do
    modes = ["smart", "root", "content"]
    current_index = Enum.find_index(modes, &(&1 == socket.assigns.search_mode)) || 0
    new_mode = Enum.at(modes, rem(current_index + 1, length(modes)))
    {:noreply, assign(socket, :search_mode, new_mode)}
  end

  def handle_event("search_root", %{"root" => root}, socket) do
    entries = search_dictionary(root, "root")
    status = "تم البحث عن الجذر: #{root}"
    
    {:noreply,
      socket
      |> assign(:entries, entries)
      |> assign(:search_status, status)
      |> assign(:root_suggestions, [])
      |> assign(:highlight_term, nil)
      |> assign(:current_query, root)
    }
  end

  def render(assigns) do
    theme_classes = if assigns.theme == "dark" do
      %{
        bg: "bg-gray-900",
        text: "text-white", 
        card_bg: "bg-gray-800",
        card_text: "text-gray-100",
        input_bg: "bg-gray-700",
        input_text: "text-white",
        input_border: "border-gray-600",
        button_bg: "bg-gray-700",
        empty_text: "text-gray-400"
      }
    else
      %{
        bg: "bg-gradient-to-br from-gray-50 to-gray-100",
        text: "text-gray-800",
        card_bg: "bg-white",
        card_text: "text-gray-800", 
        input_bg: "bg-white",
        input_text: "text-gray-800",
        input_border: "border-gray-300",
        button_bg: "bg-gray-800",
        empty_text: "text-gray-500"
      }
    end
    
    assigns = assign(assigns, :theme_classes, theme_classes)
    
    ~H"""
    <div class={["min-h-screen flex flex-col", @theme_classes.bg]} dir="rtl">
      <!-- Fixed Header with Search and Buttons -->
      <header class="fixed top-0 left-0 right-0 z-50 bg-gray-800 shadow-lg">
        <div class="max-w-6xl mx-auto px-4 py-4 flex items-center gap-4" dir="rtl">
          <!-- Arabic Buttons on the Right -->
          <div class="flex gap-2 shrink-0">
            <!-- Theme Toggle Button -->
            <button 
              phx-click="toggle_theme"
              class="px-3 py-2 rounded-full bg-gray-700 hover:bg-gray-600 text-white transition-colors text-sm"
              title={if @theme == "light", do: "تبديل إلى الوضع المظلم", else: "تبديل إلى الوضع المضيء"}
              style="font-family: 'Noto Naskh Arabic', serif;"
            >
              <%= if @theme == "light" do %>
                مظلم
              <% else %>
                مضيء
              <% end %>
            </button>
            
            <!-- Search Mode Toggle Button -->
            <button 
              phx-click="toggle_search_mode"
              class="px-3 py-2 rounded-full bg-gray-700 hover:bg-gray-600 text-white transition-colors text-sm"
              title={case @search_mode do
                "smart" -> "البحث الذكي (استخراج الجذر تلقائياً)"
                "root" -> "البحث في الجذور فقط"
                "content" -> "البحث في المحتوى"
                _ -> "تبديل وضع البحث"
              end}
              style="font-family: 'Noto Naskh Arabic', serif;"
            >
              <%= case @search_mode do %>
                <% "smart" -> %>
                  <span>ذكي</span>
                <% "root" -> %>
                  <span>جذر</span>
                <% "content" -> %>
                  <span>محتوى</span>
                <% _ -> %>
                  <span>بحث</span>
              <% end %>
            </button>
          </div>
          
          <!-- Search Form -->
          <form phx-change="search" phx-submit="search" class="flex-grow">
            <input
              name="query"
              type="text"
              value={@current_query}
              placeholder={case @search_mode do
                "smart" -> "اكتب أي كلمة عربية..."
                "root" -> "ابحث في الجذور العربية..."
                "content" -> "ابحث في محتوى المعجم..."
                _ -> "ابحث..."
              end}
              class={["w-full px-6 py-3 text-lg rounded-full border-2 focus:border-white focus:outline-none focus:ring-2 focus:ring-white/30 text-right", @theme_classes.input_bg, @theme_classes.input_text, @theme_classes.input_border]}
              phx-debounce="300"
              dir="rtl"
              style="font-family: 'Noto Naskh Arabic', serif;"
            />
          </form>
        </div>
      </header>

      <!-- Body with Results (with padding for fixed header) -->
      <main class="flex-grow pt-32 pb-20 px-4">
        <div class="max-w-4xl mx-auto">
          <!-- Root Suggestions -->
          <div :if={@root_suggestions != []} class={["mb-4 p-3 rounded-lg text-center", 
            if(@theme == "dark", do: "bg-gray-700 text-gray-200", else: "bg-blue-50 text-blue-800")]}>
            <p class="mb-2" style="font-family: 'Noto Naskh Arabic', serif;"> 
              لم يتم العثور على الجذر لـ "<%= @original_query %>" ولكن هذه جذور محتملة:
            </p>
            <div class="flex flex-wrap justify-center gap-2">
              <%= for {root, index} <- Enum.with_index(@root_suggestions) do %>
                <%= if index > 0 do %>
                  <span class="text-gray-400"> | </span>
                <% end %>
                <button 
                  phx-click="search_root" 
                  phx-value-root={root}
                  class="text-blue-600 hover:text-blue-800 underline font-medium"
                  style="font-family: 'Noto Naskh Arabic', serif;"
                >
                  <%= root %>
                </button>
              <% end %>
            </div>
          </div>
          
          <!-- Search Status Message -->
          <div :if={@search_status} class={["mb-4 p-3 rounded-lg text-center", 
            if(@theme == "dark", do: "bg-gray-700 text-gray-200", else: "bg-blue-50 text-blue-800")]}>
            <%= @search_status %>
          </div>
          
          <div class="space-y-4">
            <div :if={@entries == []} class={["text-center py-12", @theme_classes.empty_text]}>
              <div class="text-6xl mb-4">📚</div>
              <p class="text-lg" style="font-family: 'Amiri', serif;">ابدأ بكتابة جذر عربي للبحث في معجم لسان العرب</p>
            </div>
        
        <div :for={entry <- @entries} class={["rounded-lg shadow-md p-6 border-r-4 border-gray-600", @theme_classes.card_bg]}>
          <!-- Entry ID: <%= entry.id %> -->
          <h2 class={["text-2xl font-bold text-gray-800 mb-3 text-right"]} style="font-family: 'Amiri', serif;">
            <%= entry.root %>
          </h2>
          <div class={["text-sm text-right mb-3", if(@theme == "dark", do: "text-gray-300", else: "text-gray-600")]}>
            <strong>الحروف:</strong> <%= entry.letters %>
            <div :if={entry.letters && entry.letters != ""} class="mt-2">
              <strong>معاني الحروف:</strong>
              <div class="mt-1 pr-4">
                <%= case parse_letter_meanings(entry.letters) do %>
                  <% {:ok, parsed_meanings} -> %>
                    <%= for {letter, meanings} <- parsed_meanings do %>
                      <div class="mb-2">
                        <strong><%= letter %>:</strong> <%= meanings %>
                      </div>
                    <% end %>
                  <% {:error, _raw_text} -> %>
                    <div class="mb-1 text-gray-400">لا توجد معاني محددة للحروف</div>
                <% end %>
              </div>
            </div>
          </div>
          
          <div class={["text-right leading-relaxed", @theme_classes.card_text]} style="font-family: 'Noto Naskh Arabic', 'Amiri', serif; font-size: 1.1rem; line-height: 2;">
            <%= if MapSet.member?(@expanded_entries, entry.id) do %>
              <div class="whitespace-pre-wrap"><%= highlight_content(entry.content, @highlight_term) %></div>
            <% else %>
              <%= highlight_content(String.slice(entry.content, 0, 400), @highlight_term) %>
              <span :if={String.length(entry.content) > 400} class="text-gray-600">...</span>
            <% end %>
          </div>
          
          <div :if={String.length(entry.content) > 400} class={["mt-4 pt-3 text-center", if(@theme == "dark", do: "border-t border-gray-600", else: "border-t border-gray-100")]}>
            <button 
              phx-click="toggle_expand" 
              phx-value-entry-id={entry.id}
              class={["px-6 py-2 text-white rounded-full transition-colors font-medium", @theme_classes.button_bg, if(@theme == "dark", do: "hover:bg-gray-600", else: "hover:bg-gray-900")]}
            >
              <%= if MapSet.member?(@expanded_entries, entry.id) do %>
                إخفاء النص ▲
              <% else %>
                عرض النص كاملاً ▼
              <% end %>
            </button>
          </div>
        </div>
          </div>
        </div>
      </main>

      <!-- Footer -->
      <footer class="bg-gray-800 text-white py-6 text-center">
        <!-- Made with ❤️ for Ali & Rose -->
        <p class="text-lg" style="font-family: 'Amiri', serif;">
          Made with ❤️ for Quran
        </p>
      </footer>
    </div>
    """
  end

  # Smart search with root extraction and suggestions
  defp smart_search_with_suggestions(query) when is_binary(query) do
    # Extract possible roots
    possible_roots = ArabicRootExtractor.extract_root(query)
    special_roots = ArabicRootExtractor.extract_special_patterns(query)
    all_candidates = Enum.uniq(special_roots ++ possible_roots ++ [query])
    
    # Try to find matches for each candidate root
    root_results = all_candidates
    |> Enum.flat_map(fn candidate ->
      results = search_real_database(candidate, "root")
      if results != [], do: [{candidate, results}], else: []
    end)
    
    case root_results do
      [{found_root, results}] when found_root == query ->
        # Direct match found
        {results, nil, [], nil}
        
      [{found_root, results}] ->
        # Single root match found (different from query)
        status = "تم البحث عن الجذر: #{found_root}"
        {results, status, [], nil}
        
      multiple when length(multiple) > 1 ->
        # Multiple possible roots found - use the first one but show all as suggestions
        [{first_root, first_results} | _] = multiple
        found_roots = Enum.map(multiple, &elem(&1, 0))
        status = "تم العثور على عدة جذور محتملة، تم عرض نتائج: #{first_root}"
        {first_results, status, Enum.drop(found_roots, 1), nil}
        
      [] ->
        # No root matches found - show suggestions or search content
        if length(all_candidates) > 1 do
          # Show root suggestions
          {[], nil, Enum.take(all_candidates, 5), nil}
        else
          # Search in content and highlight
          content_results = search_real_database(query, "content")
          if content_results != [] do
            status = "لم يتم العثور على الجذر، يتم عرض النتائج من المحتوى"
            {content_results, status, [], query}
          else
            {[], "لم يتم العثور على نتائج للكلمة: #{query}", [], nil}
          end
        end
    end
  end
  
  # Basic search for specific mode
  defp search_dictionary(query, mode) when is_binary(query) do
    query = String.trim(query)
    
    case query do
      "" -> 
        []
      q when byte_size(q) >= 1 ->
        search_real_database(q, mode)
    end
  end

  defp search_real_database(query, mode) do
    db_path = System.get_env("DATABASE_PATH") || Path.join([File.cwd!(), "lisan_arab_merged.sqlite"])
    
    case Exqlite.Sqlite3.open(db_path) do
      {:ok, conn} ->
        try do
          # Search based on mode: root for precise lookup, content for full-text search
          sql = if mode == "content" do
            """
            SELECT id, root, content, letters, letter_meanings 
            FROM lisan 
            WHERE content LIKE ? 
            AND content != ''
            AND content IS NOT NULL
            ORDER BY LENGTH(root), root
            LIMIT 20
            """
          else
            """
            SELECT id, root, content, letters, letter_meanings 
            FROM lisan 
            WHERE root LIKE ? 
            AND root != ''
            AND root IS NOT NULL
            ORDER BY LENGTH(root), root
            LIMIT 20
            """
          end
          
          search_pattern = "%#{query}%"
          
          case Exqlite.Sqlite3.prepare(conn, sql) do
            {:ok, statement} ->
              case Exqlite.Sqlite3.bind(statement, [search_pattern]) do
                :ok ->
                  results = fetch_all_rows(conn, statement)
                  Exqlite.Sqlite3.release(conn, statement)
                  Exqlite.Sqlite3.close(conn)
                  results
                
                error ->
                  Exqlite.Sqlite3.release(conn, statement)
                  Exqlite.Sqlite3.close(conn)
                  error_result("Bind error: #{inspect(error)}")
              end
            
            error ->
              Exqlite.Sqlite3.close(conn)
              error_result("Prepare error: #{inspect(error)}")
          end
        rescue
          e ->
            Exqlite.Sqlite3.close(conn)
            error_result("Database error: #{inspect(e)}")
        end
        
      error ->
        error_result("Connection error: #{inspect(error)}")
    end
  rescue
    e ->
      error_result("Search error: #{inspect(e)}")
  end

  defp fetch_all_rows(conn, statement, acc \\ []) do
    case Exqlite.Sqlite3.step(conn, statement) do
      {:row, [id, root, content, letters, letter_meanings]} ->
        entry = %{
          id: id || 0,
          root: to_string(root || ""),
          content: to_string(content || ""),
          letters: to_string(letters || ""),
          letter_meanings: to_string(letter_meanings || "")
        }
        fetch_all_rows(conn, statement, [entry | acc])
        
      :done ->
        Enum.reverse(acc)
        
      {:error, reason} ->
        error_result("Row fetch error: #{inspect(reason)}")
    end
  end

  defp error_result(message) do
    [%{
      id: 0,
      root: "خطأ",
      content: "حدث خطأ في البحث: #{message}",
      letters: "خ ط أ",
      letter_meanings: "رسالة خطأ"
    }]
  end

  # Helper function to get current letter meanings from the new system
  defp parse_letter_meanings(letters_str) when is_binary(letters_str) do
    # Extract individual letters from the letters string (comma-separated format)
    letters = letters_str
              |> String.trim()
              |> String.split(",")
              |> Enum.map(&String.trim/1)
              |> Enum.reject(&(&1 == ""))
              |> Enum.uniq()  # Remove duplicates
    
    # Get meanings from the new letter_meanings table
    meanings_map = letters
                   |> Enum.map(fn letter ->
                     case ElixirPhoenixSimple.LetterMeanings.get_letter_meanings(letter) do
                       {:ok, [_|_] = meanings} ->
                         {letter, Enum.join(meanings, "، ")}
                       _ ->
                         nil
                     end
                   end)
                   |> Enum.reject(&is_nil/1)
    
    case meanings_map do
      [] -> {:error, ""}
      meanings -> {:ok, meanings}
    end
  end

  defp parse_letter_meanings(_), do: {:error, ""}
  
  # Helper function to highlight search terms in content
  defp highlight_content(content, nil), do: Phoenix.HTML.raw(content)
  defp highlight_content(content, term) when is_binary(term) do
    highlighted = String.replace(
      content, 
      term, 
      "<mark style='background-color: yellow; padding: 2px; border-radius: 2px;'>#{term}</mark>",
      global: true
    )
    Phoenix.HTML.raw(highlighted)
  end
  defp highlight_content(content, _), do: Phoenix.HTML.raw(content)
end