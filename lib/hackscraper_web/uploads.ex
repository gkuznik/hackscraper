defmodule HackScraperWeb.Uploads do
  @moduledoc """
  Helpers for the image uploads used by the hackathon and series forms.
  """
  use HackScraperWeb, :verified_routes

  import Phoenix.LiveView, only: [allow_upload: 3, consume_uploaded_entries: 3]

  @max_file_size 8_000_000

  def allow_image_upload(socket) do
    allow_upload(socket, :image,
      auto_upload: true,
      accept: ["image/*"],
      max_entries: 1,
      max_file_size: @max_file_size
    )
  end

  @doc """
  Moves the uploaded image (if any) into the uploads directory and puts its
  public path into `params["image"]`.
  """
  def put_uploaded_image(socket, params) do
    uploads =
      consume_uploaded_entries(socket, :image, fn %{path: path}, entry ->
        filename = entry.uuid <> String.downcase(Path.extname(entry.client_name))
        dest = Path.join(Application.fetch_env!(:hackscraper, :uploads_dir), filename)
        # File.rename/2 fails across file systems, so copy instead
        File.cp!(path, dest)
        File.rm(path)
        {:ok, ~p"/uploads/#{filename}"}
      end)

    case uploads do
      [image | _] -> Map.put(params, "image", image)
      [] -> params
    end
  end
end
