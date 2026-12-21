defmodule Supabase.Storage.Endpoints do
  @moduledoc false

  alias Supabase.Storage.URL

  def bucket_path do
    "/bucket"
  end

  def bucket_path_with_id(id) do
    URL.bucket_path("bucket", id)
  end

  def bucket_path_to_empty(id) do
    with {:ok, path} <- bucket_path_with_id(id) do
      {:ok, path <> "/empty"}
    end
  end

  def file_move do
    "/object/move"
  end

  def file_copy do
    "/object/copy"
  end

  def file_upload(bucket, path) do
    URL.object_path("object", bucket, path)
  end

  def file_upload_to_url(bucket, path) do
    URL.object_path("object/upload/sign", bucket, path)
  end

  def file_update(bucket, object_path) do
    URL.object_path("object", bucket, object_path)
  end

  def file_info(bucket, wildcard) do
    URL.object_path("object/info/authenticated", bucket, wildcard)
  end

  def file_list(bucket) do
    URL.bucket_path("object/list", bucket)
  end

  def file_list_v2(bucket) do
    URL.bucket_path("object/list-v2", bucket)
  end

  def file_remove(bucket) do
    URL.bucket_path("object", bucket)
  end

  def file_signed_url(bucket, path) do
    URL.object_path("object/sign", bucket, path)
  end

  def file_signed_url(bucket) do
    URL.bucket_path("object/sign", bucket)
  end

  def file_upload_signed_url(bucket, path) do
    URL.object_path("object/upload/sign", bucket, path)
  end

  def file_download(bucket, wildcard) do
    URL.object_path("object/authenticated", bucket, wildcard)
  end

  def file_render(bucket, wildcard) do
    URL.object_path("render/image/authenticated", bucket, wildcard)
  end

  def cdn_purge(bucket) do
    URL.bucket_path("cdn", bucket, encode_all: true)
  end

  def cdn_purge(bucket, path) do
    URL.object_path("cdn", bucket, path, encode_all: true)
  end
end
