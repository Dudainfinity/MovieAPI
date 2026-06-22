module Api
  module V1
    class MoviesController < ApplicationController
      # GET /api/v1/movies/search?query=...&page=1
      def search
        query = params[:query].to_s.strip
        if query.blank?
          return render_error("o parâmetro 'query' é obrigatório", :bad_request)
        end

        payload = client.search(query, page: page_param)
        render json: MovieSerializer.collection(payload)
      end

      # GET /api/v1/movies/popular?page=1
      def popular
        payload = client.popular(page: page_param)
        render json: MovieSerializer.collection(payload)
      end

      # GET /api/v1/movies/:id
      def show
        movie = client.find(params[:id])
        render json: MovieSerializer.detail(movie)
      end

      private

      def client
        @client ||= TmdbClient.new
      end

      def page_param
        page = params[:page].to_i
        page.positive? ? page : 1
      end
    end
  end
end
