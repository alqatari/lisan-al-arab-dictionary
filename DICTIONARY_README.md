# Phoenix LiveView Dictionary Implementation

This is the **Elixir/Phoenix LiveView** implementation of the Lisan Al-Arab dictionary with self-contained database.

## Quick Start

```bash
# Install dependencies
mix deps.get

# Start the server
mix phx.server
```

**Visit:** http://localhost:4000/dictionary

## What's Included

- ✅ **Phoenix LiveView app** with real-time search
- ✅ **SQLite database** (53MB) with 9,010 Arabic dictionary entries
- ✅ **Arabic RTL support** with proper fonts
- ✅ **Search-as-you-type** with debouncing
- ✅ **Functional programming** patterns throughout

## Project Structure

```
elixir_phoenix_simple/
├── lib/elixir_phoenix_simple_web/live/
│   └── dictionary_live.ex          # Main LiveView module
├── lisan_arab_merged.sqlite         # Local database copy
├── mix.exs                          # Dependencies
└── assets/                          # CSS, JS, fonts
```

## Key Features Demonstrated

### 1. Functional Event Handling
```elixir
def handle_event("search", %{"query" => query}, socket) do
  entries = search_dictionary(query)  # Pure function
  {:noreply, assign(socket, :entries, entries)}  # Immutable state
end
```

### 2. Real-time UI Updates
```heex
<input phx-change="search" phx-debounce="300" />
```

### 3. Pattern Matching
```elixir
case File.exists?(db_path) do
  true -> perform_search()
  false -> return_demo_data()
end
```

## Testing the Search

Try these Arabic terms:
- `كتب` (books)
- `علم` (knowledge) 
- `قرأ` (read)
- `كتابة` (writing)

## Functional Programming Concepts

1. **Immutable State**: All state changes create new state
2. **Pure Functions**: `search_dictionary/1` has no side effects
3. **Pattern Matching**: Elegant control flow with case statements
4. **Functional Pipelines**: Data flows through `|>` operators
5. **Actor Model**: Each LiveView runs in its own process

## Phoenix LiveView Benefits

- **Real-time without JavaScript**: All logic on server
- **Functional state management**: Explicit state transformations
- **Hot code reloading**: Changes appear immediately
- **Built-in WebSocket handling**: No manual connection management
- **Server-side rendering**: SEO friendly, fast initial load