# Converte o payload bruto do TMDb numa representação enxuta e estável da nossa API.
#
# Isolar essa transformação garante que a forma da nossa resposta não fique
# acoplada ao formato do TMDb: se o provedor mudar (ou for trocado), só este
# arquivo muda.
module MovieSerializer
  IMAGE_BASE = "https://image.tmdb.org/t/p/w500".freeze

  module_function

  # Item resumido (usado em listas: busca e populares).
  def summary(movie)
    {
      id: movie["id"],
      title: movie["title"],
      overview: movie["overview"].presence,
      release_date: movie["release_date"].presence,
      rating: movie["vote_average"],
      poster_url: image_url(movie["poster_path"])
    }
  end

  # Detalhe completo de um filme.
  def detail(movie)
    summary(movie).merge(
      tagline: movie["tagline"].presence,
      runtime: movie["runtime"],
      genres: Array(movie["genres"]).map { |g| g["name"] },
      homepage: movie["homepage"].presence,
      imdb_id: movie["imdb_id"]
    )
  end

  # Lista paginada (busca/populares compartilham o mesmo envelope do TMDb).
  def collection(payload)
    {
      page: payload["page"],
      total_pages: payload["total_pages"],
      total_results: payload["total_results"],
      results: Array(payload["results"]).map { |m| summary(m) }
    }
  end

  def image_url(path)
    path.present? ? "#{IMAGE_BASE}#{path}" : nil
  end
end
