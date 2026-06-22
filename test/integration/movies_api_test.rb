require "test_helper"

class MoviesApiTest < ActionDispatch::IntegrationTest
  BASE = "https://api.themoviedb.org/3".freeze

  test "raiz descreve a API" do
    get "/"
    assert_response :success
    body = JSON.parse(response.body)
    assert_equal "MovieAPI", body["name"]
    assert body["endpoints"].present?
  end

  test "GET search retorna coleção serializada" do
    stub_request(:get, "#{BASE}/search/movie")
      .with(query: hash_including(query: "matrix"))
      .to_return(status: 200, headers: { "Content-Type" => "application/json" }, body: {
        page: 1, total_pages: 1, total_results: 1,
        results: [ {
          id: 603, title: "The Matrix", overview: "Um hacker...",
          release_date: "1999-03-30", vote_average: 8.2, poster_path: "/poster.jpg"
        } ]
      }.to_json)

    get "/api/v1/movies/search", params: { query: "matrix" }
    assert_response :success
    body = JSON.parse(response.body)
    assert_equal 1, body["total_results"]
    movie = body["results"].first
    assert_equal "The Matrix", movie["title"]
    assert_equal "https://image.tmdb.org/t/p/w500/poster.jpg", movie["poster_url"]
  end

  test "GET search sem query retorna 400" do
    get "/api/v1/movies/search", params: { query: "" }
    assert_response :bad_request
    assert_match "query", JSON.parse(response.body)["error"]
  end

  test "GET popular retorna coleção" do
    stub_request(:get, "#{BASE}/movie/popular")
      .with(query: hash_including({}))
      .to_return(status: 200, headers: { "Content-Type" => "application/json" }, body: {
        page: 1, total_pages: 5, total_results: 100,
        results: [ { id: 1, title: "Filme Popular", vote_average: 7.5, poster_path: nil } ]
      }.to_json)

    get "/api/v1/movies/popular"
    assert_response :success
    body = JSON.parse(response.body)
    assert_equal 5, body["total_pages"]
    assert_nil body["results"].first["poster_url"]
  end

  test "GET show retorna detalhe com gêneros" do
    stub_request(:get, "#{BASE}/movie/603")
      .with(query: hash_including({}))
      .to_return(status: 200, headers: { "Content-Type" => "application/json" }, body: {
        id: 603, title: "The Matrix", overview: "Um hacker...",
        release_date: "1999-03-30", vote_average: 8.2, poster_path: "/p.jpg",
        runtime: 136, tagline: "A realidade é uma ilusão",
        genres: [ { id: 28, name: "Ação" }, { id: 878, name: "Ficção científica" } ]
      }.to_json)

    get "/api/v1/movies/603"
    assert_response :success
    body = JSON.parse(response.body)
    assert_equal 136, body["runtime"]
    assert_equal [ "Ação", "Ficção científica" ], body["genres"]
  end

  test "filme inexistente retorna 404" do
    stub_request(:get, "#{BASE}/movie/424242")
      .with(query: hash_including({}))
      .to_return(status: 404, body: {}.to_json)

    get "/api/v1/movies/424242"
    assert_response :not_found
  end

  test "TMDb indisponível retorna 502" do
    stub_request(:get, "#{BASE}/movie/popular")
      .with(query: hash_including({}))
      .to_return(status: 503, body: "down")

    get "/api/v1/movies/popular"
    assert_response :bad_gateway
  end
end
