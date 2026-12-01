defmodule HackScraper.Events.Series do
  use Ecto.Schema
  use Flop.Schema
  import Ecto.Changeset
  import HackScraper.Validations

  @flop_options [
    filterable: [:text, :image],
    sortable: [:name, :url],
    adapter_opts: [
      compound_fields: [text: [:name, :url, :description]]
    ],
    max_limit: 30,
    default_limit: 15
  ]

  schema "series" do
    field :name, :string
    field :description, :string
    field :image, :string
    field :url, :string

    has_many :hackathons, HackScraper.Events.Hackathon

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(series, attrs) do
    series
    |> cast(attrs, [:name, :url, :image, :description])
    |> validate_required([:name, :description])
    |> validate_length(:name, max: 255)
    |> validate_url(:url)
    |> validate_url(:image, allow_relative: true)
    |> unsafe_validate_unique(:name, HackScraper.Repo)
    |> unique_constraint(:name)
  end
end
