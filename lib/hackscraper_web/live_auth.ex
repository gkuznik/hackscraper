defmodule HackScraperWeb.LiveAuth do
  @moduledoc """
  Role based authorization for LiveViews.

  Use `on_mount {HackScraperWeb.LiveAuth, role}` to require at least `role`,
  or `deny/1` to reject an action from within callbacks.
  """
  use HackScraperWeb, :verified_routes

  import Phoenix.LiveView
  alias HackScraper.Accounts

  def on_mount(role, _params, _session, socket) do
    if Accounts.can_do?(socket.assigns[:current_user], role) do
      {:cont, socket}
    else
      {:halt, unauthorized(socket)}
    end
  end

  def deny(socket), do: {:noreply, unauthorized(socket)}

  defp unauthorized(socket) do
    socket
    |> put_flash(:error, "You are not authorized to access this page.")
    |> redirect(to: ~p"/")
  end
end
