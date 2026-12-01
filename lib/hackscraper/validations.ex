defmodule HackScraper.Validations do
  @moduledoc """
  Shared changeset validations.
  """
  import Ecto.Changeset

  @max_url_length 2048

  @doc """
  Validates that `field` is an absolute `http(s)` URL.

  ## Options

    * `:allow_relative` - also accept relative URLs without a scheme
      (e.g. local uploads like `/uploads/...`)
  """
  def validate_url(changeset, field, opts \\ []) do
    allow_relative? = Keyword.get(opts, :allow_relative, false)

    changeset
    |> validate_length(field, max: @max_url_length)
    |> validate_change(field, fn ^field, value ->
      cond do
        allow_relative? and relative?(value) -> []
        http_url?(value) -> []
        true -> [{field, "must be a valid http(s) URL"}]
      end
    end)
  end

  @doc """
  Prepares `other_urls` params: forms submit them as a newline separated string,
  which is split into a list so it can be cast to `{:array, :string}`.
  """
  def split_other_urls(attrs) when is_map(attrs) do
    Enum.into(attrs, %{}, fn
      {key, value} when key in [:other_urls, "other_urls"] and is_binary(value) ->
        {key, String.split(value, ~r/[\s,]+/, trim: true)}

      pair ->
        pair
    end)
  end

  def split_other_urls(attrs), do: attrs

  @doc """
  Normalizes the secondary URLs (trimmed, no blanks, no duplicates, without the
  primary `url`) and validates each of them.
  """
  def validate_other_urls(changeset, field \\ :other_urls, primary \\ :url) do
    changeset =
      update_change(changeset, field, fn urls ->
        primary_url = get_field(changeset, primary)
        normalize_urls(urls || [], primary_url)
      end)

    # the primary url might have changed without other_urls changing
    changeset =
      if changed?(changeset, primary) and not changed?(changeset, field) do
        urls = get_field(changeset, field) || []
        normalized = normalize_urls(urls, get_field(changeset, primary))
        if normalized != urls, do: put_change(changeset, field, normalized), else: changeset
      else
        changeset
      end

    validate_change(changeset, field, fn ^field, urls ->
      urls
      |> Enum.reject(&(http_url?(&1) and String.length(&1) <= @max_url_length))
      |> Enum.map(&{field, "contains an invalid http(s) URL: #{&1}"})
    end)
  end

  @doc """
  Trims, drops blanks/duplicates and the given primary URL.
  """
  def normalize_urls(urls, primary_url \\ nil) do
    urls
    |> Enum.reject(&is_nil/1)
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == "" or &1 == primary_url))
    |> Enum.uniq()
  end

  defp relative?(value) do
    match?(%URI{scheme: nil, host: nil}, URI.parse(value))
  end

  defp http_url?(value) do
    case URI.parse(value) do
      %URI{scheme: scheme, host: host} when scheme in ["http", "https"] and is_binary(host) ->
        host != ""

      _ ->
        false
    end
  end
end
