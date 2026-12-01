defmodule HackScraper.Events do
  @moduledoc """
  The Events context.
  """

  import Ecto.Query, warn: false
  alias HackScraper.Repo

  alias HackScraper.Events.{Hackathon, Series, Suggestion}

  @doc """
  Returns the list of series.

  ## Examples

      iex> list_series()
      [%Series{}, ...]

  """
  def list_series do
    Repo.all(Series)
  end

  @doc """
  Gets a single series.

  Raises `Ecto.NoResultsError` if the Series does not exist.

  ## Examples

      iex> get_series!(123)
      %Series{}

      iex> get_series!(456)
      ** (Ecto.NoResultsError)

  """
  def get_series!(id), do: Repo.get!(Series, id)

  @doc """
  Gets a single series with its hackathons preloaded, newest first.
  """
  def get_series_with_hackathons!(id) do
    hackathons = from h in Hackathon, order_by: [desc: h.start_date]
    Series |> Repo.get!(id) |> Repo.preload(hackathons: hackathons)
  end

  @doc """
  Creates a series.

  ## Examples

      iex> create_series(%{field: value})
      {:ok, %Series{}}

      iex> create_series(%{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def create_series(attrs \\ %{}) do
    %Series{}
    |> Series.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a series.

  ## Examples

      iex> update_series(series, %{field: new_value})
      {:ok, %Series{}}

      iex> update_series(series, %{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def update_series(%Series{} = series, attrs) do
    series
    |> Series.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a series.

  ## Examples

      iex> delete_series(series)
      {:ok, %Series{}}

      iex> delete_series(series)
      {:error, %Ecto.Changeset{}}

  """
  def delete_series(%Series{} = series) do
    Repo.delete(series)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking series changes.

  ## Examples

      iex> change_series(series)
      %Ecto.Changeset{data: %Series{}}

  """
  def change_series(%Series{} = series, attrs \\ %{}) do
    Series.changeset(series, attrs)
  end

  @doc """
  Returns the list of hackathons.

  ## Examples

      iex> list_hackathons()
      [%Hackathon{}, ...]

  """
  def list_hackathons() do
    Repo.all(Hackathon) |> Repo.preload(:series)
  end

  @doc """
  Returns the next `limit` hackathons in the future, ordered by soonest first.

  Example:

      iex> upcoming_hackathons(5)
      [%Hackathon{}, ...]

  """
  def upcoming_hackathons(limit \\ 12) do
    Repo.all(
      from h in Hackathon,
        where: h.start_date >= fragment("NOW()"),
        order_by: [asc: h.start_date],
        limit: ^limit
    )
    |> Repo.preload(:series)
  end

  def count_hackathons do
    Repo.aggregate(Hackathon, :count, :id)
  end

  @doc """
  Gets a single hackathon.

  Raises `Ecto.NoResultsError` if the Hackathon does not exist.

  ## Examples

      iex> get_hackathon!(123)
      %Hackathon{}

      iex> get_hackathon!(456)
      ** (Ecto.NoResultsError)

  """
  def get_hackathon!(id), do: Repo.get!(Hackathon, id) |> Repo.preload(:series)

  @doc """
  Creates a hackathon.

  ## Examples

      iex> create_hackathon(%{field: value})
      {:ok, %Hackathon{}}

      iex> create_hackathon(%{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def create_hackathon(attrs \\ %{}) do
    %Hackathon{}
    |> Hackathon.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a hackathon.

  ## Examples

      iex> update_hackathon(hackathon, %{field: new_value})
      {:ok, %Hackathon{}}

      iex> update_hackathon(hackathon, %{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def update_hackathon(%Hackathon{} = hackathon, attrs) do
    hackathon
    |> Hackathon.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a hackathon.

  ## Examples

      iex> delete_hackathon(hackathon)
      {:ok, %Hackathon{}}

      iex> delete_hackathon(hackathon)
      {:error, %Ecto.Changeset{}}

  """
  def delete_hackathon(%Hackathon{} = hackathon) do
    Repo.delete(hackathon)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking hackathon changes.

  ## Examples

      iex> change_hackathon(hackathon)
      %Ecto.Changeset{data: %Hackathon{}}

  """
  def change_hackathon(%Hackathon{} = hackathon, attrs \\ %{}) do
    Hackathon.changeset(hackathon, attrs)
  end

  @doc """
  Returns the list of suggestions.

  ## Examples

      iex> list_suggestions()
      [%Suggestion{}, ...]

  """
  def list_suggestions do
    Repo.all(Suggestion)
  end

  @doc """
  Gets a single suggestion.

  Raises `Ecto.NoResultsError` if the Suggestion does not exist.

  ## Examples

      iex> get_suggestion!(123)
      %Suggestion{}

      iex> get_suggestion!(456)
      ** (Ecto.NoResultsError)

  """
  def get_suggestion!(id), do: Repo.get!(Suggestion, id)
  def get_suggestion_with_creator!(id), do: Repo.get!(Suggestion, id) |> Repo.preload(:creator)

  @doc """
  Creates a suggestion.

  ## Examples

      iex> create_suggestion(%{field: value})
      {:ok, %Suggestion{}}

      iex> create_suggestion(%{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def create_suggestion(attrs \\ %{}) do
    %Suggestion{}
    |> Suggestion.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Gets a suggestion by user and hackathon.
  Returns nil if not found.
  """
  def get_suggestion_by_user_and_hackathon(user_id, hackathon_id) do
    Repo.get_by(Suggestion, creator_id: user_id, hackathon_id: hackathon_id)
  end

  @doc """
  Updates a suggestion.

  ## Examples

      iex> update_suggestion(suggestion, %{field: new_value})
      {:ok, %Suggestion{}}

      iex> update_suggestion(suggestion, %{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def update_suggestion(%Suggestion{} = suggestion, attrs) do
    suggestion
    |> Suggestion.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking suggestion changes.

  ## Examples

      iex> change_suggestion(suggestion)
      %Ecto.Changeset{data: %Suggestion{}}

  """
  def change_suggestion(%Suggestion{} = suggestion, attrs \\ %{}) do
    Suggestion.changeset(suggestion, attrs)
  end

  @doc """
  Deletes a suggestion.

  ## Examples

      iex> delete_suggestion(suggestion)
      {:ok, %Suggestion{}}

      iex> delete_suggestion(suggestion)
      {:error, %Ecto.Changeset{}}

  """
  def delete_suggestion(%Suggestion{} = suggestion) do
    Repo.delete(suggestion)
  end
end
