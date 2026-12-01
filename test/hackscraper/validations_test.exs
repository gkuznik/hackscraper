defmodule HackScraper.ValidationsTest do
  use ExUnit.Case, async: true

  import Ecto.Changeset
  import HackScraper.Validations

  defp valid?(value, opts \\ []) do
    {%{}, %{url: :string}}
    |> cast(%{url: value}, [:url])
    |> validate_url(:url, opts)
    |> Map.fetch!(:valid?)
  end

  test "accepts http(s) URLs" do
    assert valid?("https://example.com/hack")
    assert valid?("http://example.com")
  end

  test "rejects other schemes and relative URLs" do
    refute valid?("javascript:alert(1)")
    refute valid?("data:text/html,hi")
    refute valid?("example.com")
    refute valid?("//example.com")
  end

  test "accepts relative URLs when allowed" do
    assert valid?("/uploads/image.png", allow_relative: true)
    refute valid?("javascript:alert(1)", allow_relative: true)
  end
end
