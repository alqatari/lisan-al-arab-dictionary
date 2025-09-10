defmodule ElixirPhoenixSimpleWeb.AdminLettersLive do
  use ElixirPhoenixSimpleWeb, :live_view

  def mount(params, _session, socket) do
    case params["user"] do
      nil ->
        {:ok, push_navigate(socket, to: "/admin/login")}
      
      username when is_binary(username) ->
        case ElixirPhoenixSimple.AdminAuth.valid_admin?(username) do
          true ->
            # Get the actual admin user data with proper name
            admin_user = case ElixirPhoenixSimple.AdminAuth.get_user_details(username) do
              {:ok, user_details} -> user_details
              {:error, _} -> %{username: username, name: "Admin User"}
            end
            admin_ip = params["ip"] || "unknown"
            
            case ElixirPhoenixSimple.LetterMeanings.list_all_letters() do
              {:ok, letters} ->
                {:ok,
                  socket
                  |> assign(:admin_user, admin_user)
                  |> assign(:admin_ip, admin_ip)
                  |> assign(:letters, letters)
                  |> assign(:editing_letter, nil)
                  |> assign(:editing_meanings, [])
                  |> assign(:show_audit, false)
                  |> assign(:audit_logs, [])
                  |> assign(:error, nil)
                  |> assign(:success, nil)
                }
              
              {:error, reason} ->
                {:ok,
                  socket
                  |> assign(:admin_user, admin_user)
                  |> assign(:admin_ip, admin_ip)
                  |> assign(:letters, [])
                  |> assign(:error, "Failed to load letters: #{inspect(reason)}")
                  |> assign(:editing_letter, nil)
                  |> assign(:editing_meanings, [])
                  |> assign(:show_audit, false)
                  |> assign(:audit_logs, [])
                  |> assign(:success, nil)
                }
            end
          
          false ->
            {:ok, push_navigate(socket, to: "/admin/login")}
        end
    end
  end

  def handle_event("logout", _params, socket) do
    {:noreply, push_navigate(socket, to: "/admin/login")}
  end

  def handle_event("edit_letter", %{"letter" => letter}, socket) do
    case ElixirPhoenixSimple.LetterMeanings.get_letter_meanings(letter) do
      {:ok, meanings} ->
        {:noreply,
          socket
          |> assign(:editing_letter, letter)
          |> assign(:editing_meanings, meanings)
          |> assign(:error, nil)
        }
      
      {:error, reason} ->
        {:noreply, assign(socket, :error, "Failed to load meanings: #{inspect(reason)}")}
    end
  end

  def handle_event("cancel_edit", _params, socket) do
    {:noreply,
      socket
      |> assign(:editing_letter, nil)
      |> assign(:editing_meanings, [])
    }
  end

  def handle_event("save_meanings", %{"meanings" => meanings_param}, socket) do
    meanings = meanings_param
                |> String.split("\n")
                |> Enum.map(&String.trim/1)
                |> Enum.reject(&(&1 == ""))
    
    case ElixirPhoenixSimple.LetterMeanings.update_letter_meanings(
      socket.assigns.editing_letter,
      meanings,
      socket.assigns.admin_user.username,
      socket.assigns.admin_ip
    ) do
      {:ok, :updated} ->
        # Refresh letters list
        case ElixirPhoenixSimple.LetterMeanings.list_all_letters() do
          {:ok, letters} ->
            {:noreply,
              socket
              |> assign(:letters, letters)
              |> assign(:editing_letter, nil)
              |> assign(:editing_meanings, [])
              |> assign(:success, "Letter meanings updated successfully!")
              |> assign(:error, nil)
            }
          
          {:error, reason} ->
            {:noreply, assign(socket, :error, "Updated but failed to refresh: #{inspect(reason)}")}
        end
      
      {:error, reason} ->
        {:noreply, assign(socket, :error, "Failed to update: #{inspect(reason)}")}
    end
  end

  def handle_event("show_audit", _params, socket) do
    case ElixirPhoenixSimple.LetterMeanings.get_audit_log(100) do
      {:ok, logs} ->
        {:noreply,
          socket
          |> assign(:show_audit, true)
          |> assign(:audit_logs, logs)
        }
      
      {:error, reason} ->
        {:noreply, assign(socket, :error, "Failed to load audit logs: #{inspect(reason)}")}
    end
  end

  def handle_event("hide_audit", _params, socket) do
    {:noreply, assign(socket, :show_audit, false)}
  end

  def handle_event("add_meaning", _params, socket) do
    {:noreply, assign(socket, :editing_meanings, socket.assigns.editing_meanings ++ [""])}
  end

  def handle_event("remove_meaning", %{"index" => index_str}, socket) do
    index = String.to_integer(index_str)
    new_meanings = List.delete_at(socket.assigns.editing_meanings, index)
    {:noreply, assign(socket, :editing_meanings, new_meanings)}
  end

  def handle_event("update_meaning", %{"index" => index_str, "value" => value}, socket) do
    index = String.to_integer(index_str)
    new_meanings = List.replace_at(socket.assigns.editing_meanings, index, value)
    {:noreply, assign(socket, :editing_meanings, new_meanings)}
  end

  def render(assigns) do
    ~H"""
    <div class="min-h-screen bg-gray-50" dir="rtl">
      <!-- Header -->
      <header class="bg-white shadow">
        <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div class="flex justify-between items-center py-6">
            <div>
              <h1 class="text-3xl font-bold text-gray-900">إدارة معاني الحروف العربية</h1>
              <p class="text-gray-600">مرحباً، <%= @admin_user.name %></p>
            </div>
            
            <div class="flex space-x-4 space-x-reverse">
              <button 
                phx-click="show_audit"
                class="bg-blue-600 hover:bg-blue-700 text-white px-4 py-2 rounded-md text-sm font-medium"
              >
                سجل التعديلات
              </button>
              
              <a 
                href="/"
                class="bg-green-600 hover:bg-green-700 text-white px-4 py-2 rounded-md text-sm font-medium"
              >
                المعجم
              </a>
              
              <button 
                phx-click="logout"
                class="bg-red-600 hover:bg-red-700 text-white px-4 py-2 rounded-md text-sm font-medium"
              >
                خروج
              </button>
            </div>
          </div>
        </div>
      </header>

      <!-- Success/Error Messages -->
      <div :if={@success} class="bg-green-50 border border-green-200 text-green-800 px-4 py-3 rounded-md mx-4 mt-4">
        <%= @success %>
      </div>
      
      <div :if={@error} class="bg-red-50 border border-red-200 text-red-800 px-4 py-3 rounded-md mx-4 mt-4">
        <%= @error %>
      </div>

      <!-- Main Content -->
      <main class="max-w-7xl mx-auto py-6 px-4 sm:px-6 lg:px-8">
        <%= if @show_audit do %>
          <!-- Audit Log View -->
          <div class="bg-white shadow rounded-lg">
            <div class="px-6 py-4 border-b border-gray-200 flex justify-between items-center">
              <h2 class="text-xl font-semibold text-gray-900">سجل التعديلات</h2>
              <button 
                phx-click="hide_audit"
                class="text-gray-500 hover:text-gray-700"
              >
                ✕
              </button>
            </div>
            
            <div class="overflow-x-auto">
              <table class="min-w-full divide-y divide-gray-200">
                <thead class="bg-gray-50">
                  <tr>
                    <th class="px-6 py-3 text-right text-xs font-medium text-gray-500 uppercase tracking-wider">التاريخ</th>
                    <th class="px-6 py-3 text-right text-xs font-medium text-gray-500 uppercase tracking-wider">الحرف</th>
                    <th class="px-6 py-3 text-right text-xs font-medium text-gray-500 uppercase tracking-wider">المستخدم</th>
                    <th class="px-6 py-3 text-right text-xs font-medium text-gray-500 uppercase tracking-wider">IP Address</th>
                    <th class="px-6 py-3 text-right text-xs font-medium text-gray-500 uppercase tracking-wider">الإجراء</th>
                  </tr>
                </thead>
                <tbody class="bg-white divide-y divide-gray-200">
                  <tr :for={log <- @audit_logs}>
                    <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-900">
                      <%= log.timestamp %>
                    </td>
                    <td class="px-6 py-4 whitespace-nowrap text-sm font-medium text-gray-900">
                      <%= log.letter %>
                    </td>
                    <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-900">
                      <%= log.admin_username %>
                    </td>
                    <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-500">
                      <%= log.admin_ip %>
                    </td>
                    <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-500">
                      <%= log.action %>
                    </td>
                  </tr>
                </tbody>
              </table>
            </div>
          </div>
        <% else %>
          <!-- Letters Management View -->
          <%= if @editing_letter do %>
            <!-- Edit Form -->
            <div class="bg-white shadow rounded-lg mb-6">
              <div class="px-6 py-4 border-b border-gray-200">
                <h2 class="text-xl font-semibold text-gray-900">تعديل معاني الحرف: <%= @editing_letter %></h2>
              </div>
              
              <div class="p-6">
                <form phx-submit="save_meanings">
                  <div class="space-y-4">
                    <div :for={{meaning, index} <- Enum.with_index(@editing_meanings)} class="flex items-center space-x-2 space-x-reverse">
                      <input 
                        type="text"
                        name={"meaning_#{index}"}
                        value={meaning}
                        phx-blur="update_meaning"
                        phx-value-index={index}
                        class="flex-1 px-3 py-2 border border-gray-300 rounded-md focus:outline-none focus:ring-amber-500 focus:border-amber-500"
                        placeholder="معنى الحرف..."
                      />
                      <button 
                        type="button"
                        phx-click="remove_meaning"
                        phx-value-index={index}
                        class="text-red-600 hover:text-red-800"
                      >
                        ✕
                      </button>
                    </div>
                    
                    <button 
                      type="button"
                      phx-click="add_meaning"
                      class="text-blue-600 hover:text-blue-800 text-sm"
                    >
                      + إضافة معنى جديد
                    </button>
                  </div>
                  
                  <textarea 
                    name="meanings"
                    class="hidden"
                    style="display: none;"
                  ><%= Enum.join(@editing_meanings, "\n") %></textarea>
                  
                  <div class="mt-6 flex space-x-4 space-x-reverse">
                    <button 
                      type="submit"
                      class="bg-gray-800 hover:bg-gray-900 text-white px-6 py-2 rounded-md font-medium"
                    >
                      حفظ التغييرات
                    </button>
                    
                    <button 
                      type="button"
                      phx-click="cancel_edit"
                      class="bg-gray-300 hover:bg-gray-400 text-gray-700 px-6 py-2 rounded-md font-medium"
                    >
                      إلغاء
                    </button>
                  </div>
                </form>
              </div>
            </div>
          <% end %>

          <!-- Letters Grid -->
          <div class="bg-white shadow rounded-lg">
            <div class="px-6 py-4 border-b border-gray-200">
              <h2 class="text-xl font-semibold text-gray-900">الحروف العربية ومعانيها</h2>
            </div>
            
            <div class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6 p-6">
              <div :for={letter_data <- @letters} class="border border-gray-200 rounded-lg p-4 hover:shadow-md transition-shadow">
                <div class="flex justify-between items-start mb-3">
                  <h3 class="text-2xl font-bold text-gray-800"><%= letter_data.letter %></h3>
                  <button 
                    phx-click="edit_letter"
                    phx-value-letter={letter_data.letter}
                    class="text-blue-600 hover:text-blue-800 text-sm"
                  >
                    تعديل
                  </button>
                </div>
                
                <div class="space-y-1">
                  <div :for={meaning <- letter_data.meanings} class="text-sm text-gray-700">
                    • <%= meaning %>
                  </div>
                </div>
                
                <!-- Last updated by: <%= letter_data.updated_by || "unknown" %> at <%= letter_data.updated_at || "unknown" %> -->
              </div>
            </div>
          </div>
        <% end %>
      </main>
    </div>
    """
  end
end