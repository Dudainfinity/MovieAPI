ENV["RAILS_ENV"] ||= "test"
# Chave fictícia: os testes mockam o HTTP, então nunca chega ao TMDb real.
ENV["TMDB_API_KEY"] ||= "test-key"

require_relative "../config/environment"
require "rails/test_help"
require "webmock/minitest"

# Bloqueia qualquer requisição HTTP real durante os testes.
WebMock.disable_net_connect!

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Add more helper methods to be used by all tests here...
  end
end
