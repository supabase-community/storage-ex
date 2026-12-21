defmodule Supabase.Storage.URL do
  @moduledoc false

  alias Supabase.Error

  @escape_message "Object path escapes the intended bucket endpoint"
  @url_controls ~r/[\x00-\x1F\x7F]/

  @type path_result :: {:ok, String.t()} | {:error, Error.t()}

  @doc false
  @spec bucket_path(String.t(), String.t()) :: path_result
  def bucket_path(route, bucket), do: bucket_path(route, bucket, [])

  @doc false
  @spec bucket_path(String.t(), String.t(), keyword) :: path_result
  def bucket_path(route, bucket, opts)
      when is_binary(route) and is_binary(bucket) and is_list(opts) do
    route_root = normalize_route(route)
    {request_path, query} = parse_storage_target(route_root <> bucket, :raw)

    with {:ok, request_path} <- validate_storage_url(request_path, route_root) do
      request_path =
        if Keyword.get(opts, :encode_all, false) do
          encode_storage_path(request_path, :all)
        else
          request_path
        end

      {:ok, append_query(request_path, query)}
    end
  end

  @doc false
  @spec object_path(String.t(), String.t(), String.t()) :: path_result
  def object_path(route, bucket, path) do
    object_path(route, bucket, path, [])
  end

  @doc false
  @spec object_path(String.t(), String.t(), String.t(), keyword) :: path_result
  def object_path(route, bucket, path, opts)
      when is_binary(route) and is_binary(bucket) and is_binary(path) do
    route_root = normalize_route(route)
    final_path = bucket <> "/" <> String.trim_leading(path, "/")

    {request_path, query, bucket_path} =
      if Keyword.get(opts, :encode_all, false) do
        encoded_bucket = encode_storage_path(bucket, :all)
        encoded_path = encode_storage_path(final_path, :all)
        request_path = parse_storage_target(route_root <> encoded_path, :encoded)
        bucket_path = parse_storage_target(route_root <> encoded_bucket <> "/", :encoded)
        {request_path, nil, bucket_path}
      else
        {request_path, query} = parse_storage_target(route_root <> final_path, :raw)
        {bucket_path, _query} = parse_storage_target(route_root <> bucket <> "/", :raw)
        {request_path, query, bucket_path}
      end

    with {:ok, request_path} <- validate_storage_url(request_path, route_root),
         {:ok, request_path} <-
           validate_storage_url(request_path, bucket_scope(bucket_path, route_root)) do
      {:ok, request_path |> encode_storage_path(:preserve) |> append_query(query)}
    end
  end

  @doc false
  @spec validate_storage_url(String.t(), String.t() | URI.t()) :: path_result
  def validate_storage_url(input, expected) when is_binary(input) do
    expected_uri = expected |> to_string() |> parse_url()
    input_uri = parse_url(input)

    with {:ok, input_uri, path, expected_path} <- resolve_storage_target(input_uri, expected_uri),
         :ok <- same_origin?(input_uri, expected_uri),
         path = normalize_pathname(path),
         expected_path = expected_path |> normalize_pathname() |> ensure_trailing_slash(),
         :ok <- confined?(path, expected_path) do
      {:ok, path}
    end
  end

  defp normalize_route(route) do
    route
    |> String.trim("/")
    |> then(&("/" <> &1 <> "/"))
    |> strip_url_controls()
    |> String.replace("\\", "/")
    |> normalize_pathname()
    |> ensure_trailing_slash()
  end

  defp parse_storage_target(raw, mode) do
    raw = raw |> strip_url_controls() |> String.replace("\\", "/")

    case mode do
      :encoded ->
        normalize_pathname(raw)

      :raw ->
        {path, query} = split_url_suffix(raw)
        {normalize_pathname(path), encode_query(query)}
    end
  end

  defp split_url_suffix(path) do
    case :binary.match(path, ["?", "#"]) do
      :nomatch ->
        {path, nil}

      {index, 1} ->
        target = binary_part(path, 0, index)
        delimiter = binary_part(path, index, 1)
        suffix = binary_part(path, index + 1, byte_size(path) - index - 1)

        case delimiter do
          "?" -> {target, suffix}
          "#" -> {target, nil}
        end
    end
  end

  defp encode_query(nil), do: nil

  defp encode_query(query) do
    query
    |> strip_url_controls()
    |> String.replace(~r/#.*/s, "")
    |> encode_query_string()
  end

  defp encode_query_string(query) do
    query
    |> do_encode_query()
    |> IO.iodata_to_binary()
  end

  defp do_encode_query(""), do: []

  defp do_encode_query(<<?%, high, low, rest::binary>>) do
    if hex_digit?(high) and hex_digit?(low) do
      ["%", <<high, low>> | do_encode_query(rest)]
    else
      [percent_encode(?%) | do_encode_query(<<high, low, rest::binary>>)]
    end
  end

  defp do_encode_query(<<byte, rest::binary>>) do
    if query_char?(byte) do
      [<<byte>> | do_encode_query(rest)]
    else
      [percent_encode(byte) | do_encode_query(rest)]
    end
  end

  defp query_char?(byte)
       when byte in ?A..?Z or byte in ?a..?z or byte in ?0..?9 or
              byte in [
                ?-,
                ?.,
                ?_,
                ?~,
                ?!,
                ?$,
                ?&,
                ?',
                ?(,
                ?),
                ?*,
                ?+,
                ?,,
                ?;,
                ?=,
                ?:,
                ??,
                ?/,
                ?@
              ] do
    true
  end

  defp query_char?(_byte), do: false

  defp bucket_scope(bucket_path, route_root) do
    bucket_path = normalize_pathname(bucket_path)

    if String.starts_with?(bucket_path, route_root) do
      bucket_path
      |> String.replace_prefix(route_root, "")
      |> String.split("/", parts: 2)
      |> hd()
      |> case do
        "" -> bucket_path
        segment -> route_root <> segment <> "/"
      end
    else
      bucket_path
    end
  end

  defp confined?(path, prefix) do
    if String.starts_with?(path, prefix) do
      :ok
    else
      {:error,
       Error.new(
         code: :invalid_path,
         message: @escape_message,
         service: :storage,
         metadata: %{path: path}
       )}
    end
  end

  defp normalize_pathname(path) do
    path
    |> strip_url_controls()
    |> String.replace("\\", "/")
    |> normalize_dot_segments()
  end

  defp normalize_dot_segments(path) do
    path
    |> String.split("/", trim: false)
    |> remove_dot_segments([])
    |> Enum.reverse()
    |> Enum.join("/")
  end

  defp dot_segment(segment) do
    case segment |> String.replace(~r/%2e/i, ".") |> String.downcase() do
      "." -> :single
      ".." -> :double
      _ -> :other
    end
  end

  defp remove_dot_segments([], accumulator), do: accumulator

  defp remove_dot_segments([segment | rest], accumulator) do
    case dot_segment(segment) do
      :single ->
        accumulator = if rest == [], do: ["" | accumulator], else: accumulator
        remove_dot_segments(rest, accumulator)

      :double ->
        accumulator = pop_segment(accumulator)
        accumulator = if rest == [], do: ["" | accumulator], else: accumulator
        remove_dot_segments(rest, accumulator)

      :other ->
        remove_dot_segments(rest, [segment | accumulator])
    end
  end

  defp pop_segment([]), do: []
  defp pop_segment([""] = root), do: root
  defp pop_segment([_segment | rest]), do: rest

  defp encode_storage_path(path, mode) do
    path
    |> String.split("/", trim: false)
    |> Enum.map_join("/", &encode_segment(&1, mode))
  end

  defp encode_segment(segment, :all) do
    segment
    |> do_encode_component()
    |> IO.iodata_to_binary()
  end

  defp encode_segment(segment, :preserve), do: do_encode_segment(segment) |> IO.iodata_to_binary()

  defp do_encode_component(""), do: []

  defp do_encode_component(<<byte, rest::binary>>) do
    if component_char?(byte) do
      [<<byte>> | do_encode_component(rest)]
    else
      [percent_encode(byte) | do_encode_component(rest)]
    end
  end

  defp component_char?(byte)
       when byte in ?A..?Z or byte in ?a..?z or byte in ?0..?9 or
              byte in [?-, ?., ?_, ?~, ?!, ?', ?(, ?), ?*] do
    true
  end

  defp component_char?(_byte), do: false

  defp do_encode_segment(""), do: []

  defp do_encode_segment(<<?%, high, low, rest::binary>>) do
    if hex_digit?(high) and hex_digit?(low) do
      ["%", <<high, low>> | do_encode_segment(rest)]
    else
      [percent_encode(?%) | do_encode_segment(<<high, low, rest::binary>>)]
    end
  end

  defp do_encode_segment(<<byte, rest::binary>>) do
    if path_char?(byte) do
      [<<byte>> | do_encode_segment(rest)]
    else
      [percent_encode(byte) | do_encode_segment(rest)]
    end
  end

  defp path_char?(byte)
       when byte in ?A..?Z or byte in ?a..?z or byte in ?0..?9 or
              byte in [
                ?-,
                ?.,
                ?_,
                ?~,
                ?!,
                ?$,
                ?&,
                ?',
                ?(,
                ?),
                ?*,
                ?+,
                ?,,
                ?;,
                ?=,
                ?:,
                ?@,
                ?[,
                ?]
              ] do
    true
  end

  defp path_char?(_byte), do: false

  defp hex_digit?(byte), do: byte in ?0..?9 or byte in ?A..?F or byte in ?a..?f

  defp percent_encode(byte) do
    ["%", hex_digit(div(byte, 16)), hex_digit(rem(byte, 16))]
  end

  defp hex_digit(value) when value < 10, do: ?0 + value
  defp hex_digit(value), do: ?A + value - 10

  defp append_query(path, nil), do: path
  defp append_query(path, ""), do: path <> "?"
  defp append_query(path, query), do: path <> "?" <> query

  defp strip_url_controls(value), do: String.replace(value, @url_controls, "")

  defp ensure_trailing_slash(path) do
    if String.ends_with?(path, "/"), do: path, else: path <> "/"
  end

  defp parse_url(value) do
    value
    |> strip_url_controls()
    |> String.replace("\\", "/")
    |> URI.parse()
  end

  defp resolve_storage_target(input, %URI{} = expected) do
    cond do
      absolute_url?(expected) ->
        with {:ok, expected} <- require_absolute(expected),
             {:ok, input, path} <- resolve_input(input, expected) do
          {:ok, input, path, expected.path || "/"}
        end

      relative_url?(expected) and relative_url?(input) ->
        {:ok, input, input.path || "/", expected.path || "/"}

      true ->
        {:error, escape_error(input.path)}
    end
  end

  defp absolute_url?(%URI{scheme: scheme, host: host}) do
    is_binary(scheme) and is_binary(host)
  end

  defp relative_url?(%URI{scheme: nil, host: nil}), do: true
  defp relative_url?(_uri), do: false

  defp require_absolute(%URI{scheme: scheme, host: host} = uri)
       when is_binary(scheme) and is_binary(host) do
    {:ok, uri}
  end

  defp require_absolute(_uri), do: {:error, escape_error(nil)}

  defp resolve_input(%URI{scheme: scheme, host: host} = uri, _expected)
       when is_binary(scheme) and is_binary(host) do
    {:ok, uri, uri.path || "/"}
  end

  defp resolve_input(%URI{scheme: nil, host: host} = uri, expected) when is_binary(host) do
    {:ok, %{uri | scheme: expected.scheme}, uri.path || "/"}
  end

  defp resolve_input(%URI{scheme: nil, host: nil} = uri, expected) do
    path = resolve_relative_path(uri.path || "", expected.path || "/")
    {:ok, %{expected | path: path, query: uri.query, fragment: uri.fragment}, path}
  end

  defp resolve_input(_uri, _expected), do: {:error, escape_error(nil)}

  defp resolve_relative_path("", expected_path), do: expected_path

  defp resolve_relative_path(path, expected_path) do
    if String.starts_with?(path, "/") do
      path
    else
      Path.join(Path.dirname(expected_path), path)
    end
  end

  defp same_origin?(left, right) do
    if origin(left) == origin(right) do
      :ok
    else
      {:error, escape_error(nil)}
    end
  end

  defp origin(%URI{} = uri) do
    scheme = uri.scheme && String.downcase(uri.scheme)

    {
      scheme,
      uri.host && String.downcase(uri.host),
      uri.port || default_port(scheme)
    }
  end

  defp default_port("http"), do: 80
  defp default_port("https"), do: 443
  defp default_port(_scheme), do: nil

  defp escape_error(path) do
    Error.new(
      code: :invalid_path,
      message: @escape_message,
      service: :storage,
      metadata: %{path: path}
    )
  end
end
