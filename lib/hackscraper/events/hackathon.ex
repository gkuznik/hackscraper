defmodule HackScraper.Events.Hackathon do
  use Ecto.Schema
  use Flop.Schema
  import Ecto.Changeset
  import HackScraper.Validations

  @flop_options [
    filterable: [:text, :image],
    sortable: [:name, :start_date, :end_date],
    default_order: %{
      order_by: [:start_date],
      order_directions: [:desc]
    },
    adapter_opts: [
      compound_fields: [text: [:name, :url, :description, :location]]
    ],
    max_limit: 50,
    default_limit: 30
  ]

  schema "hackathons" do
    field :name, :string
    field :description, :string
    field :location, :string
    field :image, :string
    field :url, :string
    field :other_urls, {:array, :string}, default: []
    field :start_date, :utc_datetime
    field :end_date, :utc_datetime
    belongs_to :series, HackScraper.Events.Series

    has_many :suggestions, HackScraper.Events.Suggestion

    timestamps(type: :utc_datetime)
  end

  @editable_fields [
    :name,
    :url,
    :other_urls,
    :image,
    :description,
    :location,
    :start_date,
    :end_date,
    :series_id
  ]

  @doc "Fields that can be set by users (via forms or suggestions)."
  def editable_fields, do: @editable_fields

  @doc false
  def changeset(hackathon, attrs) do
    hackathon
    |> cast(split_other_urls(attrs), @editable_fields)
    |> validate_required([:name, :url, :start_date, :end_date])
    |> validate_length(:name, max: 255)
    |> validate_length(:location, max: 255)
    |> validate_url(:url)
    |> validate_other_urls()
    |> validate_url(:image, allow_relative: true)
    |> unsafe_validate_unique([:url, :start_date], HackScraper.Repo)
    |> unique_constraint([:url, :start_date])
  end
end
