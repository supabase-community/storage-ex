defmodule Supabase.Storage.FileOptions do
  @moduledoc """
  Represents the configurable options for an File within Supabase Storage.

  This module encapsulates options that can be set or modified for a storage object. These options help in controlling behavior such as caching, content type, and whether to upsert an object.
  """

  use Ecto.Schema

  import Ecto.Changeset

  @typedoc """
  An `FileOptions` consists of the following attributes:

  - `cache_control`: The number of seconds the asset is cached in the browser and in the Supabase CDN. This is set in the `Cache-Control: max-age=<seconds>` header when provided.
  - `content_type`: Specifies the media type of the resource or data when provided.
  - `upsert`: When upsert is set to true, the file is overwritten if it exists. When set to false, an error is thrown if the object already exists. Defaults to false.
  - `metadata`: The metadata option is an object that allows you to store additional information about the file. This information can be used to filter and search for files. The metadata object can contain any key-value pairs you want to store.
  - `headers`: Optionally add extra headers to the request.
  - `receive_timeout`: Optionally set a per-request timeout in milliseconds for the upload HTTP call.
  """
  @type t :: %__MODULE__{
          cache_control: String.t() | nil,
          content_type: String.t() | nil,
          upsert: boolean(),
          metadata: map,
          headers: map,
          receive_timeout: pos_integer | nil
        }

  @fields ~w(cache_control content_type upsert metadata headers receive_timeout)a

  @primary_key false
  embedded_schema do
    field(:cache_control, :string)
    field(:content_type, :string)
    field(:upsert, :boolean, default: false)
    field(:metadata, {:map, :string}, default: %{})
    field(:headers, {:map, :string}, default: %{})
    field(:receive_timeout, :integer)
  end

  @spec parse(map) :: {:ok, t} | {:error, Ecto.Changeset.t()}
  def parse(attrs) do
    attrs =
      attrs
      |> options_map()
      |> Enum.reject(fn {_key, value} -> is_nil(value) end)
      |> Map.new()

    %__MODULE__{}
    |> cast(attrs, @fields, empty_values: [])
    |> apply_action(:parse)
  end

  defp options_map(%__MODULE__{} = opts), do: Map.from_struct(opts)
  defp options_map(opts) when is_map(opts), do: opts
end
