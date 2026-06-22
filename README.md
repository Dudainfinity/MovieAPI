<div align="center">
  <h1>MovieAPI</h1>
  <p><strong>API REST de filmes construída com Ruby on Rails 8, consumindo a API do TMDb.</strong></p>
  <p>Back-end puro (sem telas): recebe requisições, integra um serviço externo e devolve JSON limpo.</p>
</div>

---

## Visão geral

A MovieAPI é uma API REST que busca filmes, lista os mais populares e retorna detalhes,
consumindo a [API do TMDb](https://www.themoviedb.org/) como fonte de dados. O foco do
projeto é demonstrar back-end puro e integração com serviço de terceiros, com atenção a:

- **Integração isolada** — toda a conversa com o TMDb fica em um único cliente
  ([`TmdbClient`](app/services/tmdb_client.rb)), com timeouts, autenticação e tratamento
  de erros centralizados.
- **Resposta própria, não um proxy** — o JSON do TMDb é transformado por um
  [serializer](app/services/movie_serializer.rb) numa estrutura enxuta e estável. Se o
  provedor mudar de formato (ou for trocado), só o serializer muda.
- **Cache** — as respostas do TMDb são cacheadas (`Rails.cache`) para reduzir latência e
  respeitar os limites de uso da API externa.
- **Erros mapeados para HTTP correto** — recurso inexistente vira `404`, indisponibilidade
  do TMDb vira `502`, ausência de chave vira `503`, parâmetro faltando vira `400`.

## Arquitetura

```mermaid
sequenceDiagram
    participant C as Cliente
    participant API as MovieAPI (Rails)
    participant Cache as Rails.cache
    participant TMDb as API do TMDb

    C->>API: GET /api/v1/movies/search?query=matrix
    API->>Cache: busca resultado em cache
    alt cache vazio
        API->>TMDb: GET /search/movie (com api_key)
        TMDb-->>API: JSON bruto
        API->>Cache: armazena (TTL 1h)
    end
    API->>API: MovieSerializer transforma o payload
    API-->>C: JSON enxuto + status HTTP
```

## Endpoints

| Método e rota                                   | Descrição                          |
|-------------------------------------------------|------------------------------------|
| `GET /`                                         | Descritor da API (em JSON)         |
| `GET /api/v1/movies/search?query={termo}&page={n}` | Busca filmes por título         |
| `GET /api/v1/movies/popular?page={n}`           | Lista os filmes mais populares     |
| `GET /api/v1/movies/:id`                        | Detalhes de um filme               |

### Exemplo: busca

```bash
curl "http://localhost:3000/api/v1/movies/search?query=matrix"
```

```json
{
  "page": 1,
  "total_pages": 1,
  "total_results": 2,
  "results": [
    {
      "id": 603,
      "title": "Matrix",
      "overview": "Um hacker descobre a verdade sobre a realidade.",
      "release_date": "1999-03-31",
      "rating": 8.2,
      "poster_url": "https://image.tmdb.org/t/p/w500/aF9Ct2cAJj.jpg"
    }
  ]
}
```

### Exemplo: detalhes

```bash
curl "http://localhost:3000/api/v1/movies/603"
```

```json
{
  "id": 603,
  "title": "Matrix",
  "overview": "Um hacker descobre a verdade sobre a realidade.",
  "release_date": "1999-03-31",
  "rating": 8.2,
  "poster_url": "https://image.tmdb.org/t/p/w500/aF9Ct2cAJj.jpg",
  "tagline": "A realidade é uma ilusão.",
  "runtime": 136,
  "genres": ["Ação", "Ficção científica"],
  "homepage": "https://www.warnerbros.com/movies/matrix",
  "imdb_id": "tt0133093"
}
```

### Erros

| Situação                          | Status | Corpo                                   |
|-----------------------------------|--------|-----------------------------------------|
| Parâmetro `query` ausente         | `400`  | `{ "error": "o parâmetro 'query'..." }` |
| Filme inexistente                 | `404`  | `{ "error": "recurso não encontrado..." }` |
| TMDb indisponível                 | `502`  | `{ "error": "TMDb retornou status..." }` |
| Chave do TMDb ausente/ inválida   | `503`  | `{ "error": "TMDB_API_KEY..." }`        |

## Stack

| Camada            | Tecnologia              |
|-------------------|-------------------------|
| Linguagem         | Ruby 3.2                |
| Framework         | Ruby on Rails 8.1 (API) |
| Cliente HTTP      | Net::HTTP (stdlib)      |
| Cache             | Rails.cache             |
| Testes            | Minitest + WebMock      |
| Fonte de dados    | TMDb API                |

## Como rodar localmente

Pré-requisitos: Ruby 3.2+ e Bundler. É necessária uma chave da API do TMDb
(gratuita em <https://www.themoviedb.org/settings/api>).

```bash
# 1. Clone o repositório
git clone https://github.com/Dudainfinity/MovieAPI.git
cd MovieAPI

# 2. Instale as dependências
bundle install

# 3. Prepare o banco (usado por cache/jobs do Rails)
bin/rails db:prepare

# 4. Configure a chave do TMDb (uma das opções):
export TMDB_API_KEY="sua_chave_aqui"
#   ou: bin/rails credentials:edit  ->  tmdb_api_key: sua_chave_aqui

# 5. Suba o servidor
bin/rails server
```

Teste:

```bash
curl "http://localhost:3000/api/v1/movies/popular"
```

## Testes

```bash
bin/rails test
```

Os testes usam **WebMock** para simular as respostas do TMDb — a suíte roda sem rede e
sem chave real, cobrindo o cliente (sucesso, `404`, `401`, `500`, timeout) e o fluxo
HTTP completo da API (busca, populares, detalhes, validação de parâmetro e mapeamento
de erros).

## Decisões de implementação

- **Cliente isolado + serializer separado** — separa o "como falar com o TMDb" do "qual
  formato a nossa API expõe". Facilita trocar o provedor ou versionar a resposta.
- **Exceções de domínio mapeadas no `ApplicationController`** — o controller fica limpo;
  cada tipo de falha vira o status HTTP correto em um único lugar.
- **Cache por requisição** — a chave do cache ignora o `api_key`, então o segredo nunca
  vaza para a camada de cache.
- **API-only e versionada (`/api/v1`)** — sem overhead de views; o prefixo de versão
  permite evoluir a resposta sem quebrar clientes existentes.

---

Desenvolvido por [Dudainfinity](https://github.com/Dudainfinity). Dados fornecidos pela
[The Movie Database (TMDb)](https://www.themoviedb.org/).
