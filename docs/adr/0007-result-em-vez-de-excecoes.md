# 0007 — `Result`/`Failure` em vez de exceções na apresentação

**Status:** aceita

## Contexto

"Modelagem tipada de erros, sem exceções chegando cruas à interface."

## Decisão

- Datasources lançam exceções de transporte (`NetworkException`: sem conexão, 429 com Retry-After, status HTTP) e `FormatException` para dado malformado.
- O repositório é a fronteira: `guardRemote` converte tudo em `Result<T>` = `Ok(valor)` | `Err(Failure)`.
- `Failure` é `sealed`: `NoConnectionFailure`, `RateLimitFailure`, `ServerFailure`, `InvalidDataFailure`, `NotConfiguredFailure`, `UnexpectedFailure`.
- A mensagem para o usuário é decisão da apresentação (`failureMessage`). A `Failure` não carrega texto de tela, e nenhuma mensagem leva dado financeiro ou detalhe técnico.
- Só se captura `Exception` (`on Exception`), nunca `Error`: `Error` é bug e deve estourar (e ir para o Crashlytics), não virar mensagem amigável.

## Alternativas descartadas

- **Exceções até a UI com try/catch nos widgets**: o compilador não obriga a tratar e é fácil esquecer um caso.
- **`Either` do `fpdart`/`dartz`**: mesma ideia, com dependência e vocabulário funcional a mais.

## Consequências

- O `switch` exaustivo sobre `Failure` obriga cada tela a decidir o que mostrar para cada tipo de erro.
