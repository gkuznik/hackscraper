defmodule HackScraper.Worker.HackJunction do
  @moduledoc """
  Scrapes https://hackjunction.app/hackathons.

  The page is a client-rendered Next.js app that loads its events through a
  tRPC endpoint (superjson transformer), which we query directly.
  """
  import HackScraper.Worker.Common
  require Logger

  @base_url "https://hackjunction.app"

  def scrape(%{"url" => url}) do
    Logger.info("Running Hack Junction scraper...")

    events = get!(url).body["result"]["data"]["json"]

    hackathons =
      for event <- events,
          start_date = parse_date(event["startTime"]),
          end_date = parse_date(event["endTime"]),
          start_date != nil and end_date != nil do
        %{
          url: "#{@base_url}/hackathons/#{event["slug"]}",
          image: event["coverImage"] || event["featureBannerImage"] || event["logo"],
          name: String.trim(event["name"]),
          description: event["description"],
          location: if(event["eventType"] == "online", do: "Online"),
          start_date: start_date,
          end_date: end_date
        }
      end

    Logger.info("Found #{length(hackathons)} hackathons")
    {:hackathons, hackathons}
  end
end
