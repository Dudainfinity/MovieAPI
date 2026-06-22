require "net/http"
require "uri"
require "json"

# Cliente HTTP para a API do TMDb (https://developer.themoviedb.org/).
#
# Responsabilidades: montar a requisição, autenticar, tratar erros de rede/HTTP
# e devolver o JSON já parseado. A formatação da resposta da API fica a cargo
# do MovieSerializer — aqui lidamos apenas com a conversa com o serviço externo.
#
# As respostas são cacheadas (Rails.cache) para reduzir latência e o número de
# chamadas ao TMDb, que impõe limites de uso.
class TmdbClient
  BASE_URL = "https://api.themoviedb.org/3".freeze
  DEFAULT_CACHE_TTL = 1.hour
  OPEN_TIMEOUT = 3
  READ_TIMEOUT = 5

  # Erros expostos para o controller mapear em status HTTP adequados.
  class Error < StandardError; end
  class ConfigurationError < Error; end # chave ausente
  class NotFound < Error; end           # recurso inexistente no TMDb (404)
  class ServiceError < Error; end       # TMDb indisponível / resposta inesperada

  def initialize(api_key: self.class.api_key, language: "pt-BR")
    raise ConfigurationError, "TMDB_API_KEY não configurada" if api_key.blank?

    @api_key = api_key
    @language = language
  end

  def self.api_key
    Rails.application.credentials.tmdb_api_key || ENV["TMDB_API_KEY"]
  end

  def search(query, page: 1)
    get("/search/movie", query: query, page: page)
  end

  def popular(page: 1)
    get("/movie/popular", page: page)
  end

  def find(id)
    get("/movie/#{Integer(id)}")
  rescue ArgumentError, TypeError
    raise NotFound, "id de filme inválido: #{id.inspect}"
  end

  private

  def get(path, params = {})
    full_params = params.merge(api_key: @api_key, language: @language).compact
    cache_key = [ "tmdb", path, full_params.except(:api_key) ]

    Rails.cache.fetch(cache_key, expires_in: DEFAULT_CACHE_TTL) do
      request(path, full_params)
    end
  end

  def request(path, params)
    uri = URI.join(BASE_URL + "/", path.delete_prefix("/"))
    uri.query = URI.encode_www_form(params)

    response = Net::HTTP.start(uri.host, uri.port, use_ssl: true,
                               open_timeout: OPEN_TIMEOUT, read_timeout: READ_TIMEOUT) do |http|
      http.get(uri.request_uri)
    end

    handle(response)
  rescue Net::OpenTimeout, Net::ReadTimeout, SocketError, Errno::ECONNREFUSED => e
    raise ServiceError, "falha ao contatar o TMDb: #{e.message}"
  end

  def handle(response)
    case response.code.to_i
    when 200
      JSON.parse(response.body)
    when 404
      raise NotFound, "recurso não encontrado no TMDb"
    when 401
      raise ConfigurationError, "chave do TMDb inválida ou não autorizada"
    else
      raise ServiceError, "TMDb retornou status #{response.code}"
    end
  rescue JSON::ParserError
    raise ServiceError, "resposta inválida do TMDb"
  end
end
