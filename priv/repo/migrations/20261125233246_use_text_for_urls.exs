defmodule HackScraper.Repo.Migrations.UseTextForUrls do
  use Ecto.Migration

  # Scraped URLs (especially image URLs with query strings) and date hints can
  # exceed 255 characters, which made inserts crash. varchar -> text is a cheap
  # metadata-only change in Postgres.
  def change do
    for table <- [:hackathons, :suggestions, :series] do
      alter table(table) do
        modify :url, :text, from: :string
        modify :image, :text, from: :string
      end
    end

    alter table(:suggestions) do
      modify :date_hint, :text, from: :string
    end
  end
end
