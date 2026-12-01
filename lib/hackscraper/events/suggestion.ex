defmodule HackScraper.Events.Suggestion do
  use Ecto.Schema
  use Flop.Schema
  import Ecto.Changeset
  import HackScraper.Validations

  @flop_options [
    filterable: [:text, :image],
    sortable: [:name, :start_date, :end_date],
    adapter_opts: [
      compound_fields: [text: [:name, :url, :description, :location]]
    ],
    max_limit: 50,
    default_limit: 30
  ]

  schema "suggestions" do
    field :name, :string
    field :description, :string
    field :location, :string
    field :image, :string
    field :url, :string
    field :other_urls, {:array, :string}, default: []
    field :date_hint, :string
    field :start_date, :utc_datetime
    field :end_date, :utc_datetime
    belongs_to :series, HackScraper.Events.Series

    belongs_to :creator, HackScraper.Accounts.User
    belongs_to :hackathon, HackScraper.Events.Hackathon

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(suggestion, attrs) do
    suggestion
    |> cast(split_other_urls(attrs), [
      :name,
      :url,
      :other_urls,
      :image,
      :description,
      :location,
      :date_hint,
      :start_date,
      :end_date,
      :series_id,
      :creator_id,
      :hackathon_id
    ])
    |> validate_required([:name, :url])
    |> validate_length(:name, max: 255)
    |> validate_length(:location, max: 255)
    |> validate_url(:url)
    |> validate_other_urls()
    |> validate_url(:image, allow_relative: true)
    |> unsafe_validate_unique([:creator_id, :hackathon_id], HackScraper.Repo)
    |> unique_constraint([:creator_id, :hackathon_id])
    |> unsafe_validate_unique([:creator_id, :url, :start_date], HackScraper.Repo)
    |> unique_constraint([:creator_id, :url, :start_date])
  end
end
