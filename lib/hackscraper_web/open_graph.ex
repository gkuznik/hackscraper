defmodule HackScraperWeb.OpenGraph do
  @moduledoc """
  Helpers for OpenGraph / Twitter card meta tags.
  """
  alias HackScraperWeb.Endpoint

  @max_description_length 200

  def description(nil), do: ""

  def description(description) do
    if String.length(description) > @max_description_length do
      String.slice(description, 0, @max_description_length) <> "..."
    else
      description
    end
  end

  def image(nil), do: Endpoint.url() <> "/images/logo.png"
  def image("http://" <> _ = image), do: image
  def image("https://" <> _ = image), do: image
  def image("/" <> _ = image), do: Endpoint.url() <> image
  def image(image), do: Endpoint.url() <> "/" <> image
end
