# 0008 — Backend simulado para o extrato, CoinGecko para a carteira cripto

**Status:** aceita

## Contexto

O enunciado indica a API da CoinGecko "e/ou um backend simulado". A CoinGecko não tem saldo nem transações bancárias: ela dá cotações de criptomoedas.

## Decisão (opção A)

- **Extrato** vem de `SimulatedTransactionBackend`, que se comporta como uma API real:
  - JSON passando por `jsonEncode`/`jsonDecode`;
  - paginação por cursor e latência;
  - falhas sob demanda (`BACKEND_FAILURE_RATE`): sem conexão, 429 com Retry-After e 503;
  - semente fixa, para dados determinísticos.
- **Carteira cripto** no dashboard: quantidades fictícias (`demoWallet`) avaliadas com cotação real da CoinGecko.

### Mapeamento das respostas

| Origem | Campo | Domínio |
|---|---|---|
| Backend | `amount` (centavos) | `Money` |
| Backend | `direction`: `credit`/`debit` | `TransactionType.income`/`expense` |
| Backend | `status`: `settled`/`pending`/`failed`/`reversed` | `completed`/`pending`/`failed`/`reversed` |
| Backend | `created_at` ISO-8601 com fuso | `DateTime` UTC (sem fuso → rejeitado) |
| Backend | `metadata` (só escalares) | `Map<String, String>` |
| CoinGecko `/simple/price?ids=…&vs_currencies=brl` | `{"bitcoin":{"brl":1.0}}` | preço unitário `Money` (meio-para-par) |
| CoinGecko `/coins/{id}/market_chart?vs_currency=brl&days=7` | `prices: [[ms, preço]]` | `PricePoint(at UTC, price Money)` |

Valor desconhecido (direção, status), campo faltando ou tipo errado viram `FormatException` → `InvalidDataFailure` (lista branca).

### Chave e modo degradado

- Header `x-cg-demo-api-key`, chave via `--dart-define-from-file=env.json`. O `env.json` está no `.gitignore` e o `env.example.json` vai versionado.
- **Sem chave**, a composição injeta `UnavailableCryptoRepository` (Null Object), que responde `NotConfiguredFailure`. O card avisa e o resto do app funciona normalmente. Nenhuma chamada sai sem chave.

### Limite da CoinGecko

O plano Demo tem limite baixo: cerca de 30 chamadas por minuto e uma cota mensal, segundo a documentação no momento da escrita (confira em coingecko.com/en/api/pricing). Mitigações:

- cache em memória com TTL de 1 minuto por recurso;
- deduplicação de chamadas iguais em voo;
- retry com backoff para 429, respeitando o Retry-After;
- a abertura do app faz só 2 chamadas (preço + gráfico).

## Consequências

- Saldo e cotação de cripto são separados: a cripto **não** entra no saldo da conta.
- `dart-define` **não é cofre**: a chave fica no binário e dá para extraí-la do APK. O certo em produção é um backend próprio fazendo proxy da CoinGecko (a chave nunca vai para o app).
