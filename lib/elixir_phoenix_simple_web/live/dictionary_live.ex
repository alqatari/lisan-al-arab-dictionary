defmodule ElixirPhoenixSimpleWeb.DictionaryLive do
  use ElixirPhoenixSimpleWeb, :live_view
  
  def mount(_params, _session, socket) do
    {:ok, 
      socket
      |> assign(:entries, [])
      |> assign(:expanded_entries, MapSet.new())
      |> assign(:theme, "light")
    }
  end

  def handle_event("search", %{"query" => query}, socket) do
    entries = if String.trim(query) != "" do
      search_dictionary(String.trim(query))
    else
      []
    end
    
    {:noreply, assign(socket, :entries, entries)}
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
      <!-- Fixed Header with Search and Theme Toggle -->
      <header class="fixed top-0 left-0 right-0 z-50 bg-gray-800 shadow-lg">
        <div class="max-w-6xl mx-auto px-4 py-4 flex items-center justify-between">
          <form phx-change="search" phx-submit="search" class="flex-grow max-w-2xl mx-auto">
            <input
              name="query"
              type="text"
              placeholder="ابحث في الجذور العربية..."
              class={["w-full px-6 py-3 text-lg rounded-full border-2 focus:border-white focus:outline-none focus:ring-2 focus:ring-white/30 text-right", @theme_classes.input_bg, @theme_classes.input_text, @theme_classes.input_border]}
              phx-debounce="300"
              dir="rtl"
              style="font-family: 'Noto Naskh Arabic', serif;"
            />
          </form>
          
          <!-- Theme Toggle Button -->
          <button 
            phx-click="toggle_theme"
            class="ml-4 p-2 rounded-full bg-gray-700 hover:bg-gray-600 text-white transition-colors"
            title={if @theme == "light", do: "تبديل إلى الوضع المظلم", else: "تبديل إلى الوضع المضيء"}
          >
            <%= if @theme == "light" do %>
              🌙
            <% else %>
              ☀️
            <% end %>
          </button>
        </div>
      </header>

      <!-- Body with Results (with padding for fixed header) -->
      <main class="flex-grow pt-32 pb-20 px-4">
        <div class="max-w-4xl mx-auto">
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
              <div class="whitespace-pre-wrap"><%= entry.content %></div>
            <% else %>
              <%= String.slice(entry.content, 0, 400) %>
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

  # Real database search using all 9,010 entries from Lisan Al-Arab
  defp search_dictionary(query) when is_binary(query) do
    query = String.trim(query)
    
    case query do
      "" -> 
        []
      q when byte_size(q) >= 1 ->
        search_real_database(q)
    end
  end

  defp search_real_database(query) do
    db_path = System.get_env("DATABASE_PATH") || Path.join([File.cwd!(), "lisan_arab_merged.sqlite"])
    
    case Exqlite.Sqlite3.open(db_path) do
      {:ok, conn} ->
        try do
          # Search in root words only for precise dictionary lookup
          sql = """
          SELECT id, root, content, letters, letter_meanings 
          FROM lisan 
          WHERE root LIKE ? 
          AND root != ''
          AND root IS NOT NULL
          ORDER BY LENGTH(root), root
          LIMIT 20
          """
          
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
end