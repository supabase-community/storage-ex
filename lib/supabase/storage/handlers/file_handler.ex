defmodule Supabase.Storage.FileHandler do
  @moduledoc false

  alias Supabase.Client
  alias Supabase.Fetcher
  alias Supabase.Fetcher.Request
  alias Supabase.Fetcher.Response
  alias Supabase.Storage
  alias Supabase.Storage.BodyDecoder
  alias Supabase.Storage.Endpoints
  alias Supabase.Storage.File
  alias Supabase.Storage.FileOptions, as: Opts
  alias Supabase.Storage.ListV2Options, as: ListV2
  alias Supabase.Storage.SearchOptions, as: Search
  alias Supabase.Storage.TransformOptions, as: Transform

  @type bucket_id :: String.t()
  @type object_path :: Path.t()
  @type upload_source :: Path.t() | iodata() | Enumerable.t()
  @type opts :: Opts.t()
  @type search_opts :: Search.t()
  @type list_v2_opts :: ListV2.t()
  @type wildcard :: String.t()
  @type prefix :: String.t() | nil
  @type token :: String.t()

  @spec create_file(Client.t(), bucket_id, object_path, upload_source, opts) ::
          Supabase.result(Response.t())
  def create_file(%Client{} = client, bucket, object_path, source, %Opts{} = opts) do
    with {:ok, uri} <- Endpoints.file_upload(bucket, object_path) do
      client
      |> Storage.Request.base(uri, %{})
      |> Request.with_method(:post)
      |> Request.with_headers(upload_headers(opts))
      |> Request.with_headers(opts.headers)
      |> dispatch_upload(source, opts)
    end
  end

  @spec update_file(Client.t(), bucket_id, object_path, upload_source, opts) ::
          Supabase.result(Response.t())
  def update_file(%Client{} = client, bucket, object_path, source, %Opts{} = opts) do
    with {:ok, uri} <- Endpoints.file_update(bucket, object_path) do
      client
      |> Storage.Request.base(uri, %{})
      |> Request.with_method(:put)
      |> Request.with_headers(upload_headers(opts))
      |> Request.with_headers(opts.headers)
      |> dispatch_upload(source, opts)
    end
  end

  @spec create_file_to_url(Client.t(), bucket_id, token, object_path, upload_source, opts) ::
          Supabase.result(Response.t())
  def create_file_to_url(
        %Client{} = client,
        bucket,
        token,
        object_path,
        source,
        %Opts{} = opts
      ) do
    with {:ok, uri} <- Endpoints.file_upload_to_url(bucket, object_path) do
      client
      |> Storage.Request.base(uri, %{})
      |> Request.with_method(:put)
      |> Request.with_query(%{"token" => token})
      |> Request.with_headers(upload_headers(opts))
      |> Request.with_headers(opts.headers)
      |> dispatch_upload(source, opts)
    end
  end

  # Binaries are always treated as local filesystem paths. To upload raw
  # in-memory content, pass it as iodata (a list) or as a stream.
  defp dispatch_upload(req, source, %Opts{} = opts) when is_binary(source) do
    Fetcher.upload(req, source, upload_http_opts(opts))
  end

  defp dispatch_upload(req, source, %Opts{} = opts) when is_list(source) do
    content_length = source |> IO.iodata_length() |> to_string()

    req
    |> Request.with_body(source)
    |> Request.with_headers(%{"content-length" => content_length})
    |> Fetcher.request(upload_http_opts(opts))
  end

  defp dispatch_upload(req, %{__struct__: _} = stream, %Opts{} = opts) do
    req
    |> Request.with_body({:stream, stream})
    |> Fetcher.request(upload_http_opts(opts))
  end

  @spec move(Client.t(), bucket_id, object_path, object_path, String.t() | nil) ::
          Supabase.result(Response.t())
  def move(%Client{} = client, bucket_id, path, to, dest) do
    client
    |> Storage.Request.base(Endpoints.file_move())
    |> Request.with_body(%{
      bucketId: bucket_id,
      sourceKey: path,
      destinationKey: to,
      destinationBucket: dest
    })
    |> Request.with_method(:post)
    |> Fetcher.request()
  end

  @spec copy(Client.t(), bucket_id, object_path, object_path, String.t() | nil) ::
          Supabase.result(Response.t())
  def copy(%Client{} = client, bucket_id, path, to, dest) do
    client
    |> Storage.Request.base(Endpoints.file_copy())
    |> Request.with_body(%{
      bucketId: bucket_id,
      sourceKey: path,
      destinationKey: to,
      destinationBucket: dest
    })
    |> Request.with_method(:post)
    |> Fetcher.request()
  end

  @spec get_info(Client.t(), bucket_id, wildcard) :: Supabase.result(Response.t())
  def get_info(%Client{} = client, bucket_id, wildcard) do
    with {:ok, uri} <- Endpoints.file_info(bucket_id, wildcard) do
      client
      |> Storage.Request.base(uri)
      |> Request.with_body_decoder(BodyDecoder, schema: File)
      |> Fetcher.request()
    end
  end

  @spec list(Client.t(), bucket_id, prefix, search_opts) :: Supabase.result(Response.t())
  def list(%Client{} = client, bucket_id, prefix, %Search{} = opts) do
    body =
      %{
        prefix: prefix || "",
        limit: opts.limit,
        offset: opts.offset,
        sortBy: opts.sort_by,
        search: opts.search
      }
      |> Enum.reject(fn {_key, value} -> is_nil(value) end)
      |> Enum.into(%{})

    with {:ok, uri} <- Endpoints.file_list(bucket_id) do
      client
      |> Storage.Request.base(uri)
      |> Request.with_method(:post)
      |> Request.with_body_decoder(BodyDecoder, schema: File)
      |> Request.with_headers(%{"content-type" => "application/json"})
      |> Request.with_body(body)
      |> Fetcher.request()
    end
  end

  @spec list_v2(Client.t(), bucket_id, prefix, list_v2_opts) :: Supabase.result(Response.t())
  def list_v2(%Client{} = client, bucket_id, prefix, %ListV2{} = opts) do
    body =
      opts
      |> Map.from_struct()
      |> Map.merge(%{prefix: prefix || ""})
      |> Enum.reject(fn {_k, v} -> is_nil(v) end)
      |> Enum.into(%{})

    with {:ok, uri} <- Endpoints.file_list_v2(bucket_id) do
      client
      |> Storage.Request.base(uri)
      |> Request.with_headers(%{"content-type" => "application/json"})
      |> Request.with_body(body)
      |> Request.with_method(:post)
      |> Fetcher.request()
    end
  end

  @spec remove_list(Client.t(), bucket_id, list(object_path)) :: Supabase.result(Response.t())
  def remove_list(%Client{} = client, bucket_id, paths) do
    with {:ok, uri} <- Endpoints.file_remove(bucket_id) do
      client
      |> Storage.Request.base(uri)
      |> Request.with_body(%{prefixes: paths})
      |> Request.with_method(:delete)
      |> Fetcher.request()
    end
  end

  @spec create_signed_url(Client.t(), bucket_id, object_path, keyword) ::
          Supabase.result(Response.t())
  def create_signed_url(%Client{} = client, bucket_id, path, opts) do
    expires_in = Keyword.fetch!(opts, :expires_in)
    transform = Keyword.get(opts, :transform)

    with {:ok, uri} <- Endpoints.file_signed_url(bucket_id, path) do
      transform = transform_body(transform)

      body =
        if transform do
          %{expiresIn: expires_in, transform: transform}
        else
          %{expiresIn: expires_in}
        end

      client
      |> Storage.Request.base(uri)
      |> Request.with_headers(%{"content-type" => "application/json"})
      |> Request.with_body(body)
      |> Request.with_method(:post)
      |> Fetcher.request()
    end
  end

  @spec create_signed_urls(Client.t(), bucket_id, list(object_path), keyword) ::
          Supabase.result(Response.t())
  def create_signed_urls(%Client{} = client, bucket_id, paths, opts) when is_list(paths) do
    expires_in = Keyword.fetch!(opts, :expires_in)
    transform = opts |> Keyword.get(:transform) |> transform_body()

    body =
      if transform do
        %{expiresIn: expires_in, transform: transform, paths: paths}
      else
        %{expiresIn: expires_in, paths: paths}
      end

    with {:ok, uri} <- Endpoints.file_signed_url(bucket_id) do
      client
      |> Storage.Request.base(uri)
      |> Request.with_headers(%{"content-type" => "application/json"})
      |> Request.with_body(body)
      |> Request.with_method(:post)
      |> Fetcher.request()
    end
  end

  @spec create_upload_signed_url(Client.t(), bucket_id, object_path, keyword) ::
          Supabase.result(Response.t())
  def create_upload_signed_url(%Client{} = client, bucket_id, path, opts) do
    upsert? = opts[:upsert] || false

    with {:ok, uri} <- Endpoints.file_upload_signed_url(bucket_id, path) do
      client
      |> Storage.Request.base(uri)
      |> Request.with_headers(%{"x-upsert" => to_string(upsert?)})
      |> Request.with_method(:post)
      |> Fetcher.request()
    end
  end

  @spec get(Client.t(), bucket_id, object_path, map | nil, keyword) ::
          Supabase.result(Response.t())
  def get(%Client{} = client, bucket_id, wildcard, transform, opts \\ []) do
    with {:ok, uri} <-
           download_uri(bucket_id, wildcard, transform, Keyword.get(opts, :cache_nonce)) do
      client
      |> Storage.Request.base(uri)
      |> Request.with_method(:get)
      |> Request.with_headers(%{"accept" => MIME.from_path(wildcard)})
      |> Request.with_body_decoder(nil)
      |> Fetcher.request(http_opts(opts))
    end
  end

  @spec get_lazy(Client.t(), bucket_id, wildcard, term, keyword) ::
          Supabase.result(Response.t())
  def get_lazy(%Client{} = client, bucket_id, wildcard, transform, opts \\ []) do
    with {:ok, uri} <-
           download_uri(bucket_id, wildcard, transform, Keyword.get(opts, :cache_nonce)) do
      client
      |> Storage.Request.base(uri)
      |> Request.with_method(:get)
      |> Request.with_headers(%{"accept" => MIME.from_path(wildcard)})
      |> Request.with_body_decoder(nil)
      |> Fetcher.stream(nil, http_opts(opts))
    end
  end

  @spec get_lazy(Client.t(), bucket_id, wildcard, term, on_response, keyword) ::
          Supabase.result(Response.t())
        when on_response: ({Fetcher.status(), Fetcher.headers(), binary} ->
                             Supabase.result(Response.t()))
  def get_lazy(%Client{} = client, bucket_id, wildcard, transform, on_response, opts) do
    with {:ok, uri} <-
           download_uri(bucket_id, wildcard, transform, Keyword.get(opts, :cache_nonce)) do
      client
      |> Storage.Request.base(uri)
      |> Request.with_method(:get)
      |> Request.with_headers(%{"accept" => MIME.from_path(wildcard)})
      |> Request.with_body_decoder(nil)
      |> Fetcher.stream(on_response, http_opts(opts))
    end
  end

  defp download_uri(bucket_id, wildcard, transform, cache_nonce) do
    {:ok, transform} =
      if transform, do: Transform.parse(transform), else: {:ok, nil}

    transform_query = if transform, do: to_string(transform), else: ""

    with {:ok, uri} <- download_endpoint(bucket_id, wildcard, transform) do
      uri = append_query(uri, transform_query)

      uri =
        if cache_nonce,
          do: append_query(uri, URI.encode_query(%{"cacheNonce" => cache_nonce})),
          else: uri

      {:ok, uri}
    end
  end

  @spec exists(Client.t(), bucket_id, object_path) :: Supabase.result(boolean)
  def exists(%Client{} = client, bucket_id, path) do
    case get_info(client, bucket_id, path) do
      {:ok, _response} ->
        {:ok, true}

      {:error, %Supabase.Error{} = error} ->
        if missing_object?(error), do: {:ok, false}, else: {:error, error}
    end
  end

  @spec purge_cache(Client.t(), bucket_id, object_path, keyword) :: Supabase.result(Response.t())
  def purge_cache(%Client{} = client, bucket_id, path, opts) do
    query =
      if Keyword.get(opts, :transformations, false), do: %{"transformations" => "true"}, else: %{}

    with {:ok, uri} <- Endpoints.cdn_purge(bucket_id, path) do
      client
      |> Storage.Request.base(uri)
      |> Request.with_method(:delete)
      |> Request.with_query(query)
      |> Fetcher.request()
    end
  end

  defp download_endpoint(bucket_id, wildcard, nil),
    do: Endpoints.file_download(bucket_id, wildcard)

  defp download_endpoint(bucket_id, wildcard, _transform),
    do: Endpoints.file_render(bucket_id, wildcard)

  defp append_query(uri, ""), do: uri

  defp append_query(uri, query) do
    uri
    |> URI.parse()
    |> URI.append_query(query)
    |> to_string()
  end

  defp upload_headers(%Opts{} = opts) do
    %{"x-upsert" => to_string(opts.upsert)}
    |> maybe_put_header("cache-control", cache_control(opts.cache_control))
    |> maybe_put_header("content-type", opts.content_type)
    |> maybe_put_metadata(opts.metadata)
  end

  defp cache_control(nil), do: nil
  defp cache_control(cache_control), do: "max-age=#{cache_control}"

  defp maybe_put_header(headers, _name, nil), do: headers
  defp maybe_put_header(headers, name, value), do: Map.put(headers, name, value)

  defp maybe_put_metadata(headers, metadata) when is_map(metadata) and map_size(metadata) > 0 do
    encoded_metadata = metadata |> Supabase.encode_json() |> Base.encode64()
    Map.put(headers, "x-metadata", encoded_metadata)
  end

  defp maybe_put_metadata(headers, _metadata), do: headers

  defp missing_object?(%Supabase.Error{metadata: metadata}) do
    code = metadata |> Map.get(:resp_body) |> response_code()

    code == "NoSuchKey" or
      (Map.get(metadata, :resp_status) == 404 and is_nil(code))
  end

  defp response_code(%{"code" => code}) when is_binary(code), do: code
  defp response_code(_body), do: nil

  defp http_opts(opts) do
    case Keyword.get(opts, :receive_timeout) do
      nil -> []
      timeout -> [receive_timeout: timeout]
    end
  end

  defp upload_http_opts(%Opts{receive_timeout: nil}), do: []
  defp upload_http_opts(%Opts{receive_timeout: timeout}), do: [receive_timeout: timeout]

  defp transform_body(nil), do: nil

  defp transform_body(attrs) do
    {:ok, transform} = Transform.parse(attrs)

    transform
    |> Map.from_struct()
    |> Map.take([:width, :height, :resize, :quality, :format])
    |> Enum.reject(fn {_key, value} -> is_nil(value) end)
    |> Map.new()
  end
end
