defmodule HackScraperWeb.SeriesLive.Show do
  use HackScraperWeb, :live_view

  import HackScraperWeb.LiveAuth
  alias HackScraper.Events
  alias HackScraperWeb.OpenGraph

  on_mount {HackScraperWeb.UserAuth, :mount_current_user}

  @impl true
  def handle_params(%{"id" => id}, _, socket) do
    current_user = socket.assigns.current_user
    is_editor = HackScraper.Accounts.can_do?(current_user, :editor)

    if socket.assigns.live_action == :edit && !is_editor do
      deny(socket)
    else
      series = Events.get_series_with_hackathons!(id)

      {:noreply,
       socket
       |> assign(:page_title, page_title(socket.assigns.live_action, series))
       |> assign(:og_title, series.name)
       |> assign(:og_description, OpenGraph.description(series.description))
       |> assign(:og_image, OpenGraph.image(series.image))
       |> assign(:og_url, HackScraperWeb.Endpoint.url() <> ~p"/series/#{series.id}")
       |> assign(:series, series)
       |> assign(:is_editor, is_editor)}
    end
  end

  defp page_title(:show, series), do: "Series: " <> series.name
  defp page_title(:edit, series), do: "Edit " <> series.name
end
