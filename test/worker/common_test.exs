defmodule HackScraper.Worker.CommonTest do
  # the scrapers create suggestions as the user with id 1
  use HackScraper.DataCase, async: false

  import HackScraper.EventsFixtures

  alias HackScraper.Accounts.User
  alias HackScraper.Events.{Hackathon, Suggestion}
  alias HackScraper.Repo
  alias HackScraper.Worker.Common

  @tvl "https://www.tum-venture-labs.de/events/some-hackathon/"
  @actual "https://some-hackathon.example.com/"

  setup do
    Repo.insert!(%User{
      id: Common.user_id(),
      name: "bot",
      email: "bot@example.com",
      hashed_password: "x"
    })

    :ok
  end

  defp suggestion(attrs) do
    Enum.into(attrs, %{name: "Some Hackathon", date_hint: "Friday", series_id: nil})
  end

  defp bot_suggestions, do: Repo.all(from s in Suggestion, order_by: s.id)

  describe "upsert_suggestions/1" do
    test "stores other_urls without the primary url" do
      assert Common.upsert_suggestions([
               suggestion(url: @actual, other_urls: [@tvl, @actual, @tvl])
             ]) == 1

      assert [%Suggestion{url: @actual, other_urls: [@tvl]}] = bot_suggestions()
    end

    test "skips suggestions whose primary url is a secondary url of a hackathon" do
      hackathon_fixture(url: "https://example.com/main", other_urls: [@actual])

      assert Common.upsert_suggestions([suggestion(url: @actual)]) == 0
      assert bot_suggestions() == []
    end

    test "skips suggestions whose secondary url is the url of a hackathon" do
      hackathon_fixture(url: @tvl)

      assert Common.upsert_suggestions([suggestion(url: @actual, other_urls: [@tvl])]) == 0
      assert bot_suggestions() == []
    end

    test "merges an existing suggestion stored under a secondary url" do
      Common.upsert_suggestions([suggestion(url: @tvl, name: "old")])
      [%Suggestion{id: id}] = bot_suggestions()

      Common.upsert_suggestions([suggestion(url: @actual, other_urls: [@tvl], name: "new")])

      assert [%Suggestion{id: ^id, url: @actual, other_urls: [@tvl], name: "new"}] =
               bot_suggestions()
    end

    test "keeps the secondary urls of a merged suggestion" do
      old_other = "https://example.com/older"
      Common.upsert_suggestions([suggestion(url: @tvl, other_urls: [old_other])])
      Common.upsert_suggestions([suggestion(url: @actual, other_urls: [@tvl])])

      assert [%Suggestion{url: @actual, other_urls: [@tvl, ^old_other]}] = bot_suggestions()
    end

    test "removes stale duplicates when a suggestion with the primary url exists" do
      Common.upsert_suggestions([suggestion(url: @actual)])
      Common.upsert_suggestions([suggestion(url: @tvl)])
      assert length(bot_suggestions()) == 2

      Common.upsert_suggestions([suggestion(url: @actual, other_urls: [@tvl])])

      assert [%Suggestion{url: @actual, other_urls: [@tvl]}] = bot_suggestions()
    end

    test "does not merge suggestions with a different start date" do
      Common.upsert_suggestions([suggestion(url: @tvl, start_date: ~U[2024-01-01 00:00:00Z])])

      Common.upsert_suggestions([
        suggestion(url: @actual, other_urls: [@tvl], start_date: ~U[2025-01-01 00:00:00Z])
      ])

      assert [%{url: @tvl}, %{url: @actual}] = bot_suggestions()
    end
  end

  describe "upsert_hackathons/1" do
    defp hackathon(attrs) do
      Enum.into(attrs, %{
        name: "Some Hackathon",
        start_date: ~U[2025-01-01 00:00:00Z],
        end_date: ~U[2025-01-02 00:00:00Z]
      })
    end

    test "skips hackathons sharing any url and the start date" do
      hackathon_fixture(url: @tvl, start_date: ~U[2025-01-01 00:00:00Z])

      assert Common.upsert_hackathons([hackathon(url: @actual, other_urls: [@tvl])]) == 0
      assert Repo.aggregate(Hackathon, :count) == 1
    end

    test "inserts hackathons sharing a url with a different start date" do
      hackathon_fixture(url: @tvl, start_date: ~U[2024-01-01 00:00:00Z])

      assert Common.upsert_hackathons([hackathon(url: @actual, other_urls: [@tvl, @actual])]) ==
               1

      assert %Hackathon{other_urls: [@tvl]} = Repo.get_by!(Hackathon, url: @actual)
    end
  end
end
