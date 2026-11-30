# 0009 — Retry com backoff e jitter, deduplicação e respostas obsoletas

**Status:** aceita

## Contexto

"Evitar chamadas duplicadas (deduplicação, cancelamento de requisições obsoletas) e tratar HTTP 429 com retentativa e backoff exponencial."

## Decisão

### `RetryPolicy` (`core/network/retry_policy.dart`)

- Repete **429** e **5xx**. Não repete 4xx (erro do cliente não melhora repetindo) nem "sem conexão" (o repositório cai para o cache na hora).
- **Retry-After** do servidor é respeitado. Se passar do teto (8 s), não espera: a falha sobe e a tela mostra "Tente de novo em N s", em vez de travar o usuário.
- Sem Retry-After: backoff exponencial `500 ms × 2^(tentativa−1)` com **equal jitter**: metade fixa + metade sorteada. O jitter espalha os clientes que falharam juntos (evita a "manada").
- No máximo 4 tentativas. `sleep` e `Random` são injetados, então os testes não esperam de verdade.
- No extrato, o retry é **por página**: a página 2 que levou 429 é repetida do mesmo cursor, sem refazer a página 1.

### Deduplicação (`InFlight`)

- Chamadas iguais simultâneas compartilham o mesmo `Future`: a sincronização do extrato, a cotação e o gráfico de cada moeda e período.
- O `TransactionsStore` também não dispara uma segunda carga enquanto a primeira está em andamento (pull-to-refresh repetido não multiplica requisições).

### Respostas obsoletas

- A busca do extrato filtra localmente com **debounce de 400 ms**: digitar "farmácia" gera um filtro, não oito.
- Na carteira cripto, cada carga tem um número. Se uma carga mais nova começou, a resposta da antiga é descartada (`_cryptoRequest`). É o "cancelamento" do lado do cliente. O `http` não cancela o socket, e um `CancelToken` exigiria trocar para `dio`.

## Consequências

- O pior caso de espera numa página é cerca de 0,5 + 1 + 2 s de backoff antes de desistir.
