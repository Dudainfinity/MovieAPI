require "test_helper"

class TmdbClientTest < ActiveSupport::TestCase
  BASE = "https://api.themoviedb.org/3".freeze

  test "levanta ConfigurationError quando a chave está ausente" do
    assert_raises(TmdbClient::ConfigurationError) { TmdbClient.new(api_key: nil) }
  end

  test "search devolve o JSON parseado" do
    stub_request(:get, "#{BASE}/search/movie")
      .with(query: hash_including(query: "matrix"))
      .to_return(status: 200, body: { results: [ { id: 603, title: "The Matrix" } ], page: 1 }.to_json,
                 headers: { "Content-Type" => "application/json" })

    result = TmdbClient.new.search("matrix")
    assert_equal 603, result["results"].first["id"]
  end

  test "find com 404 levanta NotFound" do
    stub_request(:get, "#{BASE}/movie/999999999")
      .with(query: hash_including({}))
      .to_return(status: 404, body: { status_message: "Not Found" }.to_json)

    assert_raises(TmdbClient::NotFound) { TmdbClient.new.find(999_999_999) }
  end

  test "id não-numérico levanta NotFound sem chamar a rede" do
    assert_raises(TmdbClient::NotFound) { TmdbClient.new.find("abc") }
  end

  test "401 do TMDb levanta ConfigurationError" do
    stub_request(:get, "#{BASE}/movie/603").with(query: hash_including({}))
      .to_return(status: 401, body: {}.to_json)

    assert_raises(TmdbClient::ConfigurationError) { TmdbClient.new.find(603) }
  end

  test "erro 500 do TMDb levanta ServiceError" do
    stub_request(:get, "#{BASE}/movie/popular").with(query: hash_including({}))
      .to_return(status: 500, body: "boom")

    assert_raises(TmdbClient::ServiceError) { TmdbClient.new.popular }
  end

  test "timeout de rede levanta ServiceError" do
    stub_request(:get, "#{BASE}/movie/popular").with(query: hash_including({})).to_timeout

    assert_raises(TmdbClient::ServiceError) { TmdbClient.new.popular }
  end
end
