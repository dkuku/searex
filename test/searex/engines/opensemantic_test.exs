defmodule Searex.Engines.OpensemanticTest do
  use SearexCase, async: false

  alias Searex.Engines.Opensemantic

  describe "tags/0" do
    test "returns expected tags" do
      assert Opensemantic.tags() == ~w[files documents search]
    end
  end

  describe "about/0" do
    test "returns correct about information" do
      about = Opensemantic.about()

      assert about.website == "https://www.opensemanticsearch.org/"
      assert about.wikidata_id == nil
      assert about.official_api_documentation == "https://www.opensemanticsearch.org/dev"
      assert about.use_official_api == true
      assert about.require_api_key == false
      assert about.results == "JSON"
    end
  end

  describe "config/0" do
    test "returns correct configuration" do
      config = Opensemantic.config()

      assert config.paging == true
      assert config.time_range_support == false
      assert config.categories == ["files"]
      assert config.results_per_page == 10
      assert config.safesearch == false
      assert config.language_support == false
      assert config.max_page == 10
    end
  end

  describe "request/2" do
    import ExUnit.CaptureLog

    @tag skip: true
    test "handles connection error gracefully" do
      capture_log(fn ->
        with_cassette "opensemantic_connection_error" do
          # This will fail due to localhost dependency - we expect an error
          result = Opensemantic.request("document", %{})

          assert {:error, _reason} = result
        end
      end)
    end
  end

  describe "response/1" do
    test "parses Solr JSON response correctly" do
      json_response = %{
        "response" => %{
          "docs" => [
            %{
              "id" => "file:///path/to/document1.txt",
              "title_txt_txt_en" => "Test Document 1",
              "content_txt" => ["This is the content of document 1"],
              "file_modified_dt" => "2023-01-01T12:00:00Z"
            },
            %{
              "id" => "file:///path/to/document2.txt",
              "title_txt_txt_en" => "Test Document 2",
              "content_txt" => "This is the content of document 2",
              "file_modified_dt" => "2023-01-02T15:30:00Z"
            }
          ]
        }
      }

      results = Opensemantic.response(json_response)

      assert length(results) == 2

      first_result = hd(results)
      assert first_result.title == "Test Document 1"
      assert first_result.url == "file:///path/to/document1.txt"
      assert first_result.content == "This is the content of document 1"
      assert first_result.engine == "opensemantic"
      assert %DateTime{} = first_result.published_date
    end

    test "handles empty docs" do
      json_response = %{"response" => %{"docs" => []}}
      results = Opensemantic.response(json_response)
      assert results == []
    end

    test "handles missing response structure" do
      assert Opensemantic.response(%{"other" => "data"}) == []
      assert Opensemantic.response(%{}) == []
      assert Opensemantic.response("invalid") == []
    end

    test "handles docs with missing required fields" do
      json_response = %{
        "response" => %{
          "docs" => [
            %{
              "title_txt_txt_en" => "Document with no ID"
            },
            %{
              "id" => "file:///document2.txt"
              # missing title
            },
            %{
              "id" => "file:///document3.txt",
              "title_txt_txt_en" => "Valid Document",
              "content_txt" => nil,
              "file_modified_dt" => "invalid-date"
            }
          ]
        }
      }

      results = Opensemantic.response(json_response)

      # Only one valid document should be returned
      assert length(results) == 1

      result = hd(results)
      assert result.title == "Valid Document"
      assert result.url == "file:///document3.txt"
      assert result.content == ""
      assert result.published_date == nil
    end

    test "handles different content_txt formats" do
      json_response = %{
        "response" => %{
          "docs" => [
            %{
              "id" => "file:///doc1.txt",
              "title_txt_txt_en" => "Document 1",
              "content_txt" => ["First content"]
            },
            %{
              "id" => "file:///doc2.txt",
              "title_txt_txt_en" => "Document 2",
              "content_txt" => "String content"
            },
            %{
              "id" => "file:///doc3.txt",
              "title_txt_txt_en" => "Document 3"
              # no content_txt
            }
          ]
        }
      }

      results = Opensemantic.response(json_response)

      assert length(results) == 3
      assert Enum.at(results, 0).content == "First content"
      assert Enum.at(results, 1).content == "String content"
      assert Enum.at(results, 2).content == ""
    end
  end

  describe "integration" do
    import ExUnit.CaptureLog

    @tag skip: true
    test "handles connection error in full workflow" do
      capture_log(fn ->
        with_cassette "opensemantic_connection_error" do
          result = Opensemantic.request("document", %{})

          # We expect this to fail since Solr is not running
          assert {:error, _reason} = result
        end
      end)
    end
  end
end
