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
