defmodule Supabase.Storage.URLTest do
  use ExUnit.Case, async: false

  alias Supabase.Storage
  alias Supabase.Storage.File, as: SFile
  alias Supabase.Storage.URL

  import Mox

  setup :verify_on_exit!

  @mock Supabase.Storage.TestHTTPAdapter

  @out_of_bucket_paths [
    "../other/file",
    "../uploads-other/file",
    "../../../../rest/v1/rpc/example",
    "%2e%2e/%2e%2e/%2e%2e/%2e%2e/rest/v1/rpc/example",
    "%2E%2e/other/file",
    ".%2e/other/file",
    "%2e./other/file",
    "..\\other\\file",
    ".\t./other/file",
    ".\n./other/file",
    ".\r./other/file",
    "folder/../../other/file",
    "..",
    "../uploads"
  ]

  @out_of_route_buckets [
    "..",
    "%2e%2e",
    ".%2e",
    "%2e.",
    "../../../rest/v1/rpc",
    "../object-other/uploads"
  ]

  @cdn_purge_traversal_paths ["../other/file", "..", "folder/../../other/file"]

  @safe_paths [
    {"uploads", "folder/file.txt", "/object/uploads/folder/file.txt"},
    {"uploads", "folder/photo.jpg", "/object/uploads/folder/photo.jpg"},
    {"uploads/images", "../photo.jpg", "/object/uploads/photo.jpg"},
    {"uploads/images/deep", "../../photo.jpg", "/object/uploads/photo.jpg"},
    {"uploads", "folder/../photo.jpg", "/object/uploads/photo.jpg"},
    {"uploads", "folder/%2e%2e/photo.jpg", "/object/uploads/photo.jpg"},
    {"uploads", ".hidden/file", "/object/uploads/.hidden/file"},
    {"uploads", "a..b/file", "/object/uploads/a..b/file"},
    {"uploads", "/folder//photo.jpg", "/object/uploads/folder//photo.jpg"},
    {"uploads", "folder/a%20b.jpg", "/object/uploads/folder/a%20b.jpg"},
    {"uploads", "folder/a%252Fb.jpg", "/object/uploads/folder/a%252Fb.jpg"},
    {"uploads", "folder/name?download=1", "/object/uploads/folder/name?download=1"},
    {"uploads", "folder/name#fragment", "/object/uploads/folder/name"},
    {"uploads", "folder/file ", "/object/uploads/folder/file%20"},
    {"", "uploads/photo.jpg", "/object//uploads/photo.jpg"},
    {".", "uploads/photo.jpg", "/object/uploads/photo.jpg"},
    {"%2e", "uploads/photo.jpg", "/object/uploads/photo.jpg"},
    {"uploads/..", "uploads/photo.jpg", "/object/uploads/photo.jpg"},
    {"uploads/./images", "../photo.jpg", "/object/uploads/photo.jpg"},
    {"uploads/images/..", "photo.jpg", "/object/uploads/photo.jpg"},
    {"uploads//images", "../photo.jpg", "/object/uploads//photo.jpg"},
    {"uploads/../avatars", "photo.jpg", "/object/avatars/photo.jpg"},
    {"uploads/%2e%2e/avatars", "photo.jpg", "/object/avatars/photo.jpg"},
    {"uploads\\images", "photo.jpg", "/object/uploads/images/photo.jpg"},
    {"uploads/?query=1", "photo.jpg", "/object/uploads/?query=1/photo.jpg"},
    {"uploads/#fragment", "photo.jpg", "/object/uploads/"},
    {"my%20bucket", "folder/photo.jpg", "/object/my%20bucket/folder/photo.jpg"},
    {"my%2Fbucket", "folder/photo.jpg", "/object/my%2Fbucket/folder/photo.jpg"},
    {"my%2520bucket", "folder/photo.jpg", "/object/my%2520bucket/folder/photo.jpg"},
    {"日本語", "folder/photo.jpg", "/object/%E6%97%A5%E6%9C%AC%E8%AA%9E/folder/photo.jpg"},
    {".hidden", "folder/photo.jpg", "/object/.hidden/folder/photo.jpg"},
    {"a..b", "folder/photo.jpg", "/object/a..b/folder/photo.jpg"},
    {"my bucket", "space name/日本語.jpg",
     "/object/my%20bucket/space%20name/%E6%97%A5%E6%9C%AC%E8%AA%9E.jpg"},
    {"https://evil.example", "photo.jpg", "/object/https://evil.example/photo.jpg"},
    {"uploads", "https://evil.example/photo.jpg",
     "/object/uploads/https://evil.example/photo.jpg"}
  ]

  setup_all do
    Application.put_env(:supabase_storage, :http_client, @mock)
    on_exit(fn -> Application.delete_env(:supabase_storage, :http_client) end)
    client = Supabase.init_client!("http://localhost:54321", "test-key")

    {:ok, client: client}
  end

  setup %{client: client} do
    {:ok, storage: Storage.from(client, "uploads")}
  end

  describe "object_path/3" do
    test "rejects paths that escape the bucket" do
      for path <- @out_of_bucket_paths do
        assert {:error, %Supabase.Error{code: :invalid_path} = error} =
                 URL.object_path("object", "uploads", path)

        assert error.message == "Object path escapes the intended bucket endpoint"
      end
    end

    test "rejects buckets that escape the route" do
      for bucket <- @out_of_route_buckets do
        assert {:error, %Supabase.Error{code: :invalid_path}} =
                 URL.object_path("object", bucket, "file")
      end
    end

    test "preserves normalized destinations inside the intended route" do
      assert URL.object_path("object", "..", "object/uploads/photo.jpg") ==
               {:ok, "/object/uploads/photo.jpg"}

      assert URL.object_path(
               "object/upload/sign",
               "..",
               "sign/uploads/photo.jpg"
             ) ==
               {:ok, "/object/upload/sign/uploads/photo.jpg"}

      assert URL.object_path(
               "object/info/authenticated",
               "..",
               "authenticated/uploads/photo.jpg"
             ) ==
               {:ok, "/object/info/authenticated/uploads/photo.jpg"}

      assert URL.object_path(
               "render/image/authenticated",
               "..",
               "authenticated/uploads/photo.jpg"
             ) ==
               {:ok, "/render/image/authenticated/uploads/photo.jpg"}

      assert URL.object_path("cdn", "..", "cdn/uploads/photo.jpg", encode_all: true) ==
               {:ok, "/cdn/uploads/photo.jpg"}
    end

    test "keeps legitimate keys and normalizes only traversal segments" do
      for {bucket, path, expected} <- @safe_paths do
        assert URL.object_path("object", bucket, path) == {:ok, expected}
      end
    end

    test "keeps CDN purge segment encoding" do
      assert URL.object_path("cdn", "uploads", "folder/space name.jpg", encode_all: true) ==
               {:ok, "/cdn/uploads/folder/space%20name.jpg"}

      assert URL.object_path("cdn", "my%20bucket", "folder/file ?#", encode_all: true) ==
               {:ok, "/cdn/my%2520bucket/folder/file%20%3F%23"}

      assert URL.object_path("cdn", "uploads", "folder/%2e%2e/photo.jpg", encode_all: true) ==
               {:ok, "/cdn/uploads/folder/%252e%252e/photo.jpg"}
    end

    test "rejects literal CDN paths that escape the bucket" do
      assert {:error, %Supabase.Error{code: :invalid_path}} =
               URL.object_path("cdn", "uploads", "../other/photo.jpg", encode_all: true)
    end

    test "accepts absolute-looking keys as ordinary object paths" do
      assert URL.object_path("object", "uploads", "https://evil.example/photo.jpg") ==
               {:ok, "/object/uploads/https://evil.example/photo.jpg"}

      assert URL.object_path("object", "https://evil.example", "photo.jpg") ==
               {:ok, "/object/https://evil.example/photo.jpg"}
    end
  end

  describe "bucket_path/2" do
    test "preserves existing bucket route spelling" do
      assert URL.bucket_path("object/list", "uploads") == {:ok, "/object/list/uploads"}

      assert URL.bucket_path("object/list", "my bucket") ==
               {:ok, "/object/list/my bucket"}

      assert URL.bucket_path("cdn", "my%20bucket", encode_all: true) ==
               {:ok, "/cdn/my%2520bucket"}
    end

    test "rejects buckets that escape their route" do
      for bucket <- @out_of_route_buckets do
        assert {:error, %Supabase.Error{code: :invalid_path}} =
                 URL.bucket_path("object/list", bucket)
      end
    end
  end

  describe "validate_storage_url/2" do
    test "normalizes and accepts destinations inside an absolute endpoint" do
      expected = "https://example.invalid/proxy/storage/v1/object/uploads/"

      assert URL.validate_storage_url(
               "https://example.invalid/proxy/storage/v1/object/uploads/folder/%2e%2e/file.jpg",
               expected
             ) == {:ok, "/proxy/storage/v1/object/uploads/file.jpg"}
    end

    test "rejects origin changes and paths outside the expected prefix" do
      expected = "https://example.invalid/proxy/storage/v1/object/uploads/"

      assert {:error, %Supabase.Error{code: :invalid_path}} =
               URL.validate_storage_url(
                 "https://evil.invalid/proxy/storage/v1/object/uploads/file.jpg",
                 expected
               )

      assert {:error, %Supabase.Error{code: :invalid_path}} =
               URL.validate_storage_url(
                 "https://example.invalid/proxy/storage/v1/object/%2e%2e/%2e%2e/rest/v1/rpc",
                 expected
               )
    end

    test "normalizes encoded dot segments, backslashes and controls before checking" do
      expected = "https://example.invalid/proxy/storage/v1/object/uploads/"

      for input <- [
            "https://example.invalid/proxy/storage/v1/object/uploads/..\\..\\rest/v1/rpc",
            "https://example.invalid/proxy/storage/v1/object/uploads/%2e%2e/%2e%2e/rest/v1/rpc",
            "https://example.invalid/proxy/storage/v1/object/uploads/.\t./../rest/v1/rpc"
          ] do
        assert {:error, %Supabase.Error{code: :invalid_path}} =
                 URL.validate_storage_url(input, expected)
      end
    end

    test "supports relative route and bucket boundaries" do
      assert URL.validate_storage_url("/object/uploads/../uploads/file.jpg", "/object/uploads/") ==
               {:ok, "/object/uploads/file.jpg"}

      assert {:error, %Supabase.Error{code: :invalid_path}} =
               URL.validate_storage_url("/object/uploads/../../rest/v1/rpc", "/object/uploads/")

      assert {:error, %Supabase.Error{code: :invalid_path}} =
               URL.validate_storage_url("/object/uploads-other/file.jpg", "/object/uploads/")
    end
  end

  describe "object operation URL confinement" do
    test "every object URL operation rejects traversal before fetching", %{storage: storage} do
      for path <- @out_of_bucket_paths,
          {operation, run} <- object_operations(),
          operation != :purge_cache do
        assert_invalid(run.(storage, path), "#{operation} accepted #{inspect(path)}")
      end
    end

    test "every object URL operation rejects nested bucket traversal", %{client: client} do
      storage = Storage.from(client, "uploads/images")

      for {operation, run} <- object_operations(), operation != :purge_cache do
        assert_invalid(
          run.(storage, "../../other/photo.jpg"),
          "#{operation} escaped the nested bucket"
        )
      end
    end

    test "every object URL operation rejects an out-of-route bucket before fetching", %{
      client: client
    } do
      for bucket <- @out_of_route_buckets,
          {operation, run} <- object_operations(),
          operation != :purge_cache do
        storage = Storage.from(client, bucket)
        assert_invalid(run.(storage, "file"), "#{operation} accepted bucket #{inspect(bucket)}")
      end
    end

    test "every bucket URL operation rejects out-of-route buckets before fetching", %{
      client: client
    } do
      for bucket <- @out_of_route_buckets, {operation, run} <- bucket_operations() do
        assert_invalid(run.(client, bucket), "#{operation} accepted bucket #{inspect(bucket)}")
      end
    end

    test "purge_cache rejects literal traversal before fetching", %{storage: storage} do
      for path <- @cdn_purge_traversal_paths do
        assert_invalid(
          SFile.purge_cache(storage, path),
          "purge_cache accepted #{inspect(path)}"
        )
      end
    end

    test "download keeps the authenticated object route", %{storage: storage} do
      @mock
      |> expect(:request, fn %Supabase.Fetcher.Request{url: url}, _opts ->
        assert url.path == "/storage/v1/object/authenticated/uploads/photo.jpg"
        {:ok, %Finch.Response{status: 200, headers: [], body: "photo"}}
      end)

      assert {:ok, "photo"} = SFile.download(storage, "photo.jpg")
    end

    test "download still rejects traversal before fetching", %{storage: storage} do
      assert_invalid(SFile.download(storage, "../other/photo.jpg"))
    end
  end

  describe "public URLs" do
    test "remain unchanged for traversal-looking keys", %{storage: storage} do
      assert SFile.get_public_url(storage, "folder/../photo.jpg") ==
               {:ok,
                "http://localhost:54321/storage/v1/object/public/uploads/folder/../photo.jpg"}

      assert SFile.get_public_url(storage, "../other/photo.jpg") ==
               {:ok, "http://localhost:54321/storage/v1/object/public/uploads/../other/photo.jpg"}
    end
  end

  defp object_operations do
    [
      upload: fn storage, path -> SFile.upload(storage, ["content"], path) end,
      update: fn storage, path -> SFile.update(storage, ["content"], path) end,
      signed_upload: fn storage, path ->
        SFile.upload_to_signed_url(storage, "token", ["content"], path)
      end,
      create_signed_upload_url: fn storage, path ->
        SFile.create_signed_upload_url(storage, path)
      end,
      create_signed_url: fn storage, path ->
        SFile.create_signed_url(storage, path, expires_in: 60)
      end,
      download: fn storage, path -> SFile.download(storage, path) end,
      transformed_download: fn storage, path ->
        SFile.download(storage, path, transform: %{width: 100})
      end,
      lazy_download: fn storage, path ->
        SFile.download_lazy(storage, path, fn _response -> :ok end)
      end,
      transformed_lazy_download: fn storage, path ->
        SFile.download_lazy(storage, path, fn _response -> :ok end, transform: %{width: 100})
      end,
      info: fn storage, path -> SFile.info(storage, path) end,
      exists: fn storage, path -> SFile.exists(storage, path) end,
      purge_cache: fn storage, path -> SFile.purge_cache(storage, path) end
    ]
  end

  defp bucket_operations do
    [
      get_bucket: fn client, bucket -> Storage.get_bucket(client, bucket) end,
      update_bucket: fn client, bucket ->
        Storage.update_bucket(client, bucket, %{public: true})
      end,
      empty_bucket: fn client, bucket -> Storage.empty_bucket(client, bucket) end,
      delete_bucket: fn client, bucket -> Storage.delete_bucket(client, bucket) end,
      purge_bucket_cache: fn client, bucket ->
        Storage.purge_bucket_cache(client, bucket)
      end,
      list_objects: fn client, bucket -> client |> Storage.from(bucket) |> SFile.list() end,
      list_objects_v2: fn client, bucket ->
        client |> Storage.from(bucket) |> SFile.list_v2()
      end,
      remove_objects: fn client, bucket ->
        client |> Storage.from(bucket) |> SFile.remove(["file"])
      end,
      create_signed_urls: fn client, bucket ->
        client
        |> Storage.from(bucket)
        |> SFile.create_signed_urls(["file"], expires_in: 60)
      end
    ]
  end

  defp assert_invalid(result, message \\ "expected an invalid storage path") do
    assert {:error, %Supabase.Error{code: :invalid_path}} = result, message
  end
end
