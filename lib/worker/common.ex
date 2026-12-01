defmodule HackScraper.Worker.Common do
  alias HackScraper.Events.Suggestion
  alias HackScraper.Events.Hackathon

  # TODO setup bot accounts, use admin for now
  def user_id, do: 1

  def oban_opts, do: [queue: :scraper, priority: 2, max_attempts: 3]

  defp user_agent do
    host = HackScraperWeb.Endpoint.host()
    version = Application.spec(:hackscraper, :vsn)

    "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko; HackScraper/#{version}; #{host}) Chrome/134.0.0.0 Safari/537.3"
  end

  @workers %{
    "Devpost" =>
      {HackScraper.Worker.Devpost,
       "https://devpost.com/api/hackathons?open_to[]=public&search=munich&status[]=upcoming&status[]=open"},
    "Direct" => {HackScraper.Worker.Direct, ""},
    "Dummy" => {HackScraper.Worker.Dummy, ""},
    "Euro Defense Tech" =>
      {HackScraper.Worker.EuroDefenseTech, "https://events.eurodefense.tech/api/homepage"},
    "Get Links" => {HackScraper.Worker.GetLinks, ""},
    "Hack Junction" =>
      {HackScraper.Worker.HackJunction,
       "https://hackjunction.app/api/trpc/event.getAllFutureEvents"},
    "Huawei" => {HackScraper.Worker.Huawei, "https://huawei.agorize.com/api/v2/challenges"},
    "LabLab" => {HackScraper.Worker.LabLab, "https://lablab.ai/ai-hackathons"},
    "Luma" =>
      {HackScraper.Worker.Luma,
       "https://api2.luma.com/discover/get-paginated-events?latitude=48.13743&longitude=11.57549&pagination_limit=30&slug=tech"},
    "N3xtcoder" =>
      {HackScraper.Worker.N3xtcoder,
       "https://n3xtcoder.org/api/event-cards?offset=0&sort=desc&pageSize=6&lang=en"},
    "Taikai" => {HackScraper.Worker.Taikai, "https://api.taikai.network/api/graphql"},
    "TUM Think Tank" => {HackScraper.Worker.TUMThinkTank, "https://tumthinktank.de/events/"},
    "TUM Venture Labs" =>
      {HackScraper.Worker.TUMVentureLabs,
       "https://www.tum-venture-labs.de/index.php?p=actions/sprig-core/components/render&eventFormats[]=66989&reset=false&search=&sprig:siteId=9a1761719fed643d2a9161f9bfa109521c7487343e041b2d3541f6f497b907ed1&sprig:id=18f5b0bbf1163c3ee576f32b2b84820f55e7f2099ee44df628295be00ca478d4s-events-list&sprig:component=7b3a1f07361ad5a76557bad89bff243735691e7103956a9201f2c2959b531556&sprig:template=49f84ea3b95926b92ef6f0545f1b9613962135886d4703c8e69d52dcaacc4088events/_event-list"},
    "Unternehmertum" =>
      {HackScraper.Worker.Unternehmertum,
       "https://www.unternehmertum.de/events?filter%5B%5D=9511"}
  }
  @internal_workers %{
    "Luma.AddInfo" => HackScraper.Worker.Luma.AddInfo,
    "TUMVentureLabs.AddInfo" => HackScraper.Worker.TUMVentureLabs.AddInfo
  }

  def workers, do: @workers

  def worker_module(name) when is_binary(name) do
    case Map.fetch(@workers, name) do
      {:ok, {module, _url}} -> module
      :error -> Map.fetch!(@internal_workers, name)
    end
  end

  def worker_url(name) when is_binary(name) do
    @workers[name] |> elem(1)
  end

  def get!(api_url) do
    Req.get!(api_url, http_errors: :raise, user_agent: user_agent())
  end

  @max_redirects 5

  @doc """
  Like `get!/1`, but for user supplied URLs: only `http(s)` URLs that resolve to
  public IP addresses are fetched, and every redirect hop is checked as well
  (protection against SSRF to internal services).
  """
  def get_public!(url, redirects_left \\ @max_redirects) do
    ensure_public_url!(url)

    resp =
      Req.get!(url,
        http_errors: :raise,
        user_agent: user_agent(),
        redirect: false,
        receive_timeout: 15_000
      )

    location = Req.Response.get_header(resp, "location") |> List.first()

    cond do
      resp.status not in 300..399 or is_nil(location) ->
        resp

      redirects_left > 0 ->
        url |> URI.merge(location) |> URI.to_string() |> get_public!(redirects_left - 1)

      true ->
        raise "too many redirects for #{url}"
    end
  end

  defp ensure_public_url!(url) do
    with %URI{scheme: scheme, host: host}
         when scheme in ["http", "https"] and host not in [nil, ""] <-
           URI.parse(url),
         :ok <- check_public_host(host) do
      :ok
    else
      _ -> raise ArgumentError, "refusing to fetch non-public URL #{inspect(url)}"
    end
  end

  defp check_public_host(host) do
    if Application.get_env(:hackscraper, :ssrf_protection, true) do
      host = host |> String.trim_leading("[") |> String.trim_trailing("]") |> to_charlist()

      addrs =
        for family <- [:inet, :inet6],
            {:ok, addrs} <- [:inet.getaddrs(host, family)],
            addr <- addrs,
            do: addr

      if addrs != [] and Enum.all?(addrs, &public_ip?/1), do: :ok, else: :error
    else
      :ok
    end
  end

  defp public_ip?({a, b, _, _}) do
    not (a in [0, 10, 127] or a >= 224 or
           (a == 100 and b in 64..127) or
           (a == 169 and b == 254) or
           (a == 172 and b in 16..31) or
           (a == 192 and b == 168) or
           (a == 198 and b in 18..19))
  end

  # IPv4-mapped IPv6 address
  defp public_ip?({0, 0, 0, 0, 0, 0xFFFF, hi, lo}) do
    public_ip?({div(hi, 256), rem(hi, 256), div(lo, 256), rem(lo, 256)})
  end

  defp public_ip?({a, _, _, _, _, _, _, _} = addr) do
    # ::, ::1, unique local fc00::/7, link local fe80::/10, multicast ff00::/8
    addr not in [{0, 0, 0, 0, 0, 0, 0, 0}, {0, 0, 0, 0, 0, 0, 0, 1}] and
      Bitwise.band(a, 0xFE00) != 0xFC00 and
      Bitwise.band(a, 0xFFC0) != 0xFE80 and
      Bitwise.band(a, 0xFF00) != 0xFF00
  end

  def post_json!(api_url, json) do
    Req.post!(api_url, json: json, http_errors: :raise, user_agent: user_agent())
  end

  def split_title(nil), do: {nil, nil}

  def split_title(title) do
    parts =
      title
      |> String.replace("–", "-")
      |> String.split(" - ", parts: 2)

    name = parts |> List.first() |> String.trim()
    description = if length(parts) > 1, do: parts |> List.last() |> String.trim(), else: nil

    {name, description}
  end

  def parse_date(date_string) when is_nil(date_string) or date_string == "" do
    nil
  end

  def parse_date(date_string) do
    {:ok, date, _} = DateTime.from_iso8601(date_string)
    DateTime.truncate(date, :second)
  end

  @doc """
  hackathon with same URL -> human already checked it out -> no suggestion
  suggestion with same URL created by us -> update fields

  returns number of inserted/updated suggestions
  """
  def upsert_suggestions([]), do: 0

  def upsert_suggestions(suggestions) do
    import Ecto.Query

    urls = Enum.map(suggestions, & &1.url)

    known_urls =
      HackScraper.Repo.all(from h in Hackathon, where: h.url in ^urls, select: h.url)
      |> MapSet.new()

    # also dedupe within the batch, Postgres refuses to upsert the same row twice
    new_suggestions =
      suggestions
      |> Enum.reject(&MapSet.member?(known_urls, &1.url))
      |> Enum.uniq_by(&{&1.url, Map.get(&1, :start_date)})

    timestamp = DateTime.utc_now(:second)
    placeholders = %{timestamp: timestamp}

    with_placeholder =
      Enum.map(
        new_suggestions,
        fn s ->
          Map.put(s, :inserted_at, {:placeholder, :timestamp})
          |> Map.put(:updated_at, {:placeholder, :timestamp})
          |> Map.put(:creator_id, user_id())
        end
      )

    {num, _} =
      HackScraper.Repo.insert_all(
        Suggestion,
        with_placeholder,
        placeholders: placeholders,
        on_conflict: {:replace_all_except, [:id, :creator_id, :url, :start_date, :inserted_at]},
        conflict_target: [:creator_id, :url, :start_date]
      )

    num
  end

  @doc """
  hackathon with same URL and start date -> human already checked it out -> don't insert/update

  returns number of inserted/updated hackathons
  """
  def upsert_hackathons([]), do: 0

  def upsert_hackathons(hackathons) do
    timestamp = DateTime.utc_now(:second)
    placeholders = %{timestamp: timestamp}

    with_placeholder =
      hackathons
      |> Enum.uniq_by(&{&1.url, Map.get(&1, :start_date)})
      |> Enum.map(fn h ->
        Map.put(h, :inserted_at, {:placeholder, :timestamp})
        |> Map.put(:updated_at, {:placeholder, :timestamp})
      end)

    {num, _} =
      HackScraper.Repo.insert_all(
        Hackathon,
        with_placeholder,
        placeholders: placeholders,
        on_conflict: :nothing,
        conflict_target: [:url, :start_date]
      )

    num
  end
end
