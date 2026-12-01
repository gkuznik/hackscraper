defmodule HackScraperWeb.HackathonLive.Show do
  use HackScraperWeb, :live_view

  import HackScraperWeb.LiveAuth
  alias HackScraper.Events
  alias HackScraperWeb.OpenGraph

  on_mount {HackScraperWeb.UserAuth, :mount_current_user}

  @impl true
  def handle_params(%{"id" => id}, _, socket) do
    current_user = socket.assigns.current_user

    if socket.assigns.live_action == :edit && !current_user do
      deny(socket)
    else
      hackathon = Events.get_hackathon!(id)
      is_editor = HackScraper.Accounts.can_do?(current_user, :editor)

      suggestion =
        if current_user && !is_editor do
          Events.get_suggestion_by_user_and_hackathon(current_user.id, hackathon.id)
        else
          nil
        end

      {:noreply,
       socket
       |> assign(:page_title, page_title(socket.assigns.live_action, hackathon))
       |> assign(:og_title, hackathon.name)
       |> assign(:og_description, OpenGraph.description(hackathon.description))
       |> assign(:og_image, OpenGraph.image(hackathon.image))
       |> assign(:og_url, HackScraperWeb.Endpoint.url() <> ~p"/hackathons/#{hackathon.id}")
       |> assign(:hackathon, hackathon)
       |> assign(:suggestion, suggestion)}
    end
  end

  @impl true
  # the form patches back to this page, which reloads the hackathon in handle_params
  def handle_info({HackScraperWeb.HackathonLive.FormComponent, {:saved, _hackathon}}, socket) do
    {:noreply, socket}
  end

  def handle_info({HackScraperWeb.HackathonLive.FormComponent, {:suggestion_deleted, _}}, socket) do
    {:noreply, assign(socket, :suggestion, nil)}
  end

  defp page_title(:show, hackathon), do: "Hackathon: " <> hackathon.name
  defp page_title(:edit, hackathon), do: "Edit " <> hackathon.name
end
