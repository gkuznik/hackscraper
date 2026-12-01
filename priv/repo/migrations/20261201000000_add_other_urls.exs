defmodule HackScraper.Repo.Migrations.AddOtherUrls do
  use Ecto.Migration

  # Secondary URLs of an event (e.g. the aggregator page it was found on).
  # The primary `url` stays the prominent one; all URLs are used for
  # deduplication of scraped events.
  def change do
    for table <- [:hackathons, :suggestions] do
      alter table(table) do
        add :other_urls, {:array, :text}, null: false, default: []
      end

      create index(table, [:other_urls], using: "GIN")
    end
  end
end
