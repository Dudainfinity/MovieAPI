class ApplicationController < ActionController::API
  # Mapeia exceções do cliente TMDb para respostas JSON com status adequado.
  rescue_from TmdbClient::NotFound, with: :render_not_found
  rescue_from TmdbClient::ConfigurationError, with: :render_misconfigured
  rescue_from TmdbClient::ServiceError, with: :render_bad_gateway

  private

  def render_error(message, status)
    render json: { error: message }, status: status
  end

  def render_not_found(exception)
    render_error(exception.message, :not_found)
  end

  # 502: o problema está na dependência externa, não na requisição do cliente.
  def render_bad_gateway(exception)
    render_error(exception.message, :bad_gateway)
  end

  # 503: a API não está configurada (chave ausente/ inválida) — falha do servidor.
  def render_misconfigured(exception)
    render_error(exception.message, :service_unavailable)
  end
end
