defmodule Supabase.Storage.Request do
  @moduledoc false

  alias Supabase.Client
  alias Supabase.Fetcher.Request

  def base(%Client{} = client, path, default_headers \\ %{"content-type" => "application/json"})
      when is_binary(path) do
    client
    |> Request.new(decode_body?: true, parse_http_error?: true)
    |> Request.with_storage_url(path)
    |> Request.with_error_parser(Supabase.Storage.Error)
    |> Request.with_http_client(http_client())
    |> Request.with_headers(default_headers)
  end

  defp http_client do
    alias Supabase.Fetcher.Adapter.Finch
    Application.get_env(:supabase_storage, :http_client, Finch)
  end
end
