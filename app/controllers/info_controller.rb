class InfoController < ApplicationController
  # GET /  -> descritor legível da API, em vez de uma tela.
  def index
    render json: {
      name: "MovieAPI",
      description: "API REST de filmes, consumindo a API do TMDb.",
      version: "v1",
      endpoints: {
        "GET /api/v1/movies/search?query={termo}&page={n}" => "Busca filmes por título",
        "GET /api/v1/movies/popular?page={n}"              => "Lista os filmes mais populares",
        "GET /api/v1/movies/:id"                            => "Detalhes de um filme"
      },
      source: "https://www.themoviedb.org/"
    }
  end
end
