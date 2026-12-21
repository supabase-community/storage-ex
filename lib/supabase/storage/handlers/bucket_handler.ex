defmodule Supabase.Storage.BucketHandler do
  @moduledoc false

  alias Supabase.Client
  alias Supabase.Fetcher
  alias Supabase.Fetcher.Request
  alias Supabase.Fetcher.Response
  alias Supabase.Storage
  alias Supabase.Storage.BodyDecoder
  alias Supabase.Storage.Bucket
  alias Supabase.Storage.Endpoints

  @type bucket_id :: String.t()
  @type bucket_name :: String.t()

  @spec list(Client.t()) :: Supabase.result(Response.t())
  def list(%Client{} = client) do
    client
    |> Storage.Request.base(Endpoints.bucket_path())
    |> Request.with_method(:get)
    |> Request.with_body_decoder(BodyDecoder, schema: Bucket)
    |> Fetcher.request()
  end

  @spec retrieve_info(Client.t(), String.t()) :: Supabase.result(Response.t())
  def retrieve_info(%Client{} = client, bucket_id) do
    with {:ok, uri} <- Endpoints.bucket_path_with_id(bucket_id) do
      client
      |> Storage.Request.base(uri)
      |> Request.with_method(:get)
      |> Request.with_body_decoder(BodyDecoder, schema: Bucket)
      |> Fetcher.request()
    end
  end

  @spec create(Client.t(), Bucket.t()) :: Supabase.result(Response.t())
  def create(%Client{} = client, %Bucket{} = attrs) do
    client
    |> Storage.Request.base(Endpoints.bucket_path())
    |> Request.with_method(:post)
    |> Request.with_body(attrs)
    |> Fetcher.request()
  end

  @spec update(Client.t(), bucket_id, Bucket.t()) :: Supabase.result(Response.t())
  def update(%Client{} = client, id, attrs) do
    attrs =
      attrs
      |> Map.take([:public, :file_size_limit, :allowed_mime_types, :type])
      |> Map.update!(:file_size_limit, &encode_file_size_limit/1)

    with {:ok, uri} <- Endpoints.bucket_path_with_id(id) do
      client
      |> Storage.Request.base(uri)
      |> Request.with_method(:put)
      |> Request.with_body(attrs)
      |> Fetcher.request()
    end
  end

  @spec empty(Client.t(), bucket_id) :: Supabase.result(Response.t())
  def empty(%Client{} = client, id) do
    with {:ok, uri} <- Endpoints.bucket_path_to_empty(id) do
      client
      |> Storage.Request.base(uri)
      |> Request.with_method(:post)
      |> Fetcher.request()
    end
  end

  @spec delete(Client.t(), bucket_id) :: Supabase.result(Response.t())
  def delete(%Client{} = client, id) do
    with {:ok, uri} <- Endpoints.bucket_path_with_id(id) do
      client
      |> Storage.Request.base(uri)
      |> Request.with_method(:delete)
      |> Fetcher.request()
    end
  end

  @spec purge_cache(Client.t(), bucket_id, keyword) :: Supabase.result(Response.t())
  def purge_cache(%Client{} = client, id, opts) do
    query =
      if Keyword.get(opts, :transformations, false), do: %{"transformations" => "true"}, else: %{}

    with {:ok, uri} <- Endpoints.cdn_purge(id) do
      client
      |> Storage.Request.base(uri)
      |> Request.with_method(:delete)
      |> Request.with_query(query)
      |> Fetcher.request()
    end
  end

  defp encode_file_size_limit(nil), do: nil

  defp encode_file_size_limit(%Bucket.FileSizeLimit{unit: :byte, size: size}), do: size

  defp encode_file_size_limit(%Bucket.FileSizeLimit{} = file_size_limit),
    do: to_string(file_size_limit)
end
