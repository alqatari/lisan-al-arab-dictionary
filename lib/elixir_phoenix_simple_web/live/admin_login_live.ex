defmodule ElixirPhoenixSimpleWeb.AdminLoginLive do
  use ElixirPhoenixSimpleWeb, :live_view

  def mount(_params, session, socket) do
    # Get client IP during mount (only time connect_info is available)
    client_ip = get_connect_info(socket, :peer_data)
               |> case do
                 %{address: address} -> :inet.ntoa(address) |> to_string()
                 _ -> "unknown"
               end
    
    # Check if already logged in
    case session["admin_user"] do
      nil ->
        {:ok, 
          socket
          |> assign(:error, nil)
          |> assign(:loading, false)
          |> assign(:client_ip, client_ip)
        }
      
      _admin_user ->
        {:ok, push_navigate(socket, to: "/admin/letters")}
    end
  end

  def handle_event("login", %{"username" => username, "password" => password}, socket) do
    socket = assign(socket, :loading, true)
    
    case ElixirPhoenixSimple.AdminAuth.authenticate(username, password) do
      {:ok, admin_user} ->
        # Use the stored client IP
        client_ip = socket.assigns.client_ip
        
        # Note: Could log successful login to a separate audit table if needed
        
        {:noreply, 
          socket
          |> assign(:logged_in, true)
          |> push_navigate(to: "/admin/letters?user=#{admin_user.username}&ip=#{client_ip}")
        }
      
      {:error, _reason} ->
        {:noreply, 
          socket
          |> assign(:error, "Invalid credentials")
          |> assign(:loading, false)
        }
    end
  end

  def render(assigns) do
    ~H"""
    <div class="min-h-screen bg-gray-900 flex items-center justify-center" dir="ltr">
      <div class="max-w-md w-full space-y-8">
        <div>
          <h2 class="mt-6 text-center text-3xl font-extrabold text-white">
            لسان العرب - إدارة معاني الحروف
          </h2>
          <p class="mt-2 text-center text-sm text-gray-400">
            تسجيل دخول الأساتذة المختصين
          </p>
        </div>
        
        <form phx-submit="login" class="mt-8 space-y-6">
          <div class="rounded-md shadow-sm -space-y-px">
            <div>
              <label for="username" class="sr-only">Username</label>
              <input 
                id="username" 
                name="username" 
                type="text" 
                required 
                class="relative block w-full px-3 py-2 border border-gray-700 placeholder-gray-500 text-white bg-gray-800 rounded-t-md focus:outline-none focus:ring-gray-500 focus:border-gray-500 focus:z-10 sm:text-sm" 
                placeholder="Username"
              />
            </div>
            <div>
              <label for="password" class="sr-only">Password</label>
              <input 
                id="password" 
                name="password" 
                type="password" 
                required 
                class="relative block w-full px-3 py-2 border border-gray-700 placeholder-gray-500 text-white bg-gray-800 rounded-b-md focus:outline-none focus:ring-gray-500 focus:border-gray-500 focus:z-10 sm:text-sm" 
                placeholder="Password"
              />
            </div>
          </div>

          <div :if={@error} class="text-red-400 text-sm text-center">
            <%= @error %>
          </div>

          <div>
            <button 
              type="submit" 
              disabled={@loading}
              class="group relative w-full flex justify-center py-2 px-4 border border-transparent text-sm font-medium rounded-md text-white bg-gray-800 hover:bg-gray-900 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-gray-500 disabled:opacity-50"
            >
              <%= if @loading do %>
                <svg class="animate-spin -ml-1 mr-3 h-5 w-5 text-white" xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24">
                  <circle class="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" stroke-width="4"></circle>
                  <path class="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4zm2 5.291A7.962 7.962 0 014 12H0c0 3.042 1.135 5.824 3 7.938l3-2.647z"></path>
                </svg>
                جار التحقق...
              <% else %>
                دخول
              <% end %>
            </button>
          </div>
        </form>
      </div>
    </div>
    """
  end
end