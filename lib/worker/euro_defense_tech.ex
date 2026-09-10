defmodule HackScraper.Worker.EuroDefenseTech do
  import HackScraper.Worker.Common
  require Logger

  def scrape(%{"url" => url} = args) do
    Logger.info("Running Eurodefense scraper...")

    body = get!(url).body

    raw_events =
      [
        body["nextEvent"],
        body["otherUpcomingEvents"],
        body["joinableEvents"],
        body["pastEvents"],
        body["otherPastEvents"]
      ]
      |> List.flatten()
      |> Enum.reject(&is_nil/1)

    hackathons =
      raw_events
      |> Enum.filter(&is_hackathon?/1)
      |> Enum.map(fn event ->
        start_date = parse_date(event["startDate"])

        end_date =
          if event["durationMinutes"] do
            DateTime.add(start_date, event["durationMinutes"], :minute)
          else
            nil
          end

        event_url =
          URI.merge(url, "/events/#{event["handle"]}")
          |> to_string()

        image =
          if event["logo"] do
            URI.merge(url, event["logo"])
            |> to_string()
          else
            nil
          end

        location = event["city"] || event["location"]

        %{
          url: event_url,
          name: event["name"],
          description: nil,
          image: image,
          location: location,
          start_date: start_date,
          end_date: end_date,
          series_id: args["series_id"]
        }
      end)

    Logger.info("Found #{length(hackathons)}/#{length(raw_events)} hackathons")
    {:hackathons, hackathons}
  end

  defp is_hackathon?(event) do
    name = String.downcase(event["name"] || "")
    handle = String.downcase(event["handle"] || "")

    String.contains?(name, ["hack", "edth"]) or
      String.contains?(handle, ["hack", "edth"])
  end
end
