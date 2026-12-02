# Estratégia de testes

## Pirâmide

| Nível | Onde | O que cobre |
|---|---|---|
| Unitário — domínio | `test/core`, `test/features/*/domain` | `Money`, `DecimalToCents`, `DateRange`, `LocalCalendar`, saldo, totais, série do gráfico, filtro, períodos, agrupamento, avaliação de cripto |
| Unitário — segurança e app | `test/core/security`, `test/core/observability`, `test/app` | cifra AES-GCM do cache (ida e volta, adulteração, chave errada ou inválida, falha do Keystore), handlers de crash, flavor e escolha do app Firebase por plataforma |
| Unitário — dados | `test/features/*/data`, `test/features/crypto` | DTOs, mappers (lista branca), backend simulado, cache em disco cifrado (nada legível no disco, versão antiga apagada), repositórios (cache, desatualizado, retry, deduplicação), cliente HTTP da CoinGecko com `MockClient` |
| Unitário — ViewModels | `test/features/transactions/presentation`, `test/features/dashboard` | sequência de estados, debounce (`fake_async`), scroll infinito, filtros preservados, respostas obsoletas, preferência de saldo, biometria ao revelar o saldo (autenticado, negado, aparelho sem bloqueio, ocultar sem pedir) |
| Widget | `test/widget` | carregando, vazio, erro com nova tentativa, offline, autenticação negada mantendo o saldo oculto, desatualizado, filtros, busca, detalhes e cópia do id, fonte 2×, tema escuro, contraste e área de toque |
| Integração | `integration_test/app_flow_test.dart` | dashboard → extrato → filtro → detalhes → voltar com o filtro preservado, usando backend simulado, repositório e mapper reais |

Todos são determinísticos: relógio e calendário são injetados (UTC−3 fixo nos testes), o sorteio do jitter e a espera do retry também. A suíte passa com `TZ=UTC`, `TZ=Asia/Tokyo` e `TZ=America/Manaus`.

## Casos de borda financeiros

- lista vazia, valor zero, mil somas de dez centavos sem perder precisão;
- pendente, falha e estorno fora do saldo e dos totais;
- transação às 23:30 de São Paulo, que em UTC já é o dia seguinte;
- arredondamento meio-para-par na conversão do `double` da API (`1.005`, `0.125`, `0.135`, notação científica, negativos, estouro);
- preço × quantidade de cripto em `BigInt` sem estourar;
- soma das barras do gráfico igual ao total do período, para cada período.

## Mutação manual

Cobertura diz que a linha rodou; não diz que o teste falharia se ela estivesse errada. Para cada classe de regra, quebrei 2 a 5 pontos de propósito (inverter condição, trocar `<` por `<=`, pular uma chamada, devolver constante), rodei os testes daquela classe e desfiz a quebra.

| Classe | Mutações | Resultado |
|---|---|---|
| `DecimalToCents` | meio-para-cima; `> 5` → `>= 5`; ignora expoente; esquece sinal | 3 mortas; `>= 5` é equivalente (o `if (first != 5)` já exclui o 5) |
| `RetryPolicy` | ignora Retry-After; repete 4xx; backoff linear; `>=` → `>` nas tentativas; sem jitter | todas mortas |
| `InFlight` | não reaproveita a chamada; não libera a chave | mortas |
| `TransactionFilter` | ignora status; não tira acento; sensível à caixa; tipo invertido | mortas |
| `PeriodChoice` / `lastDays` | um dia a mais; aceita intervalo invertido | mortas |
| `TransactionCalculator.series` | conta pendente; resto no trecho errado; dia UTC em vez do local | mortas |
| `CryptoValuation` | trunca; meio sempre para cima | mortas |
| `TransactionRepositoryImpl` | nunca usa cache; `<` → `<=` no TTL; ignora `forceRefresh`; não marca desatualizado; não grava; sem deduplicação; sem retry por página | todas mortas |
| `SimulatedTransactionBackend` / `SocketConnectivity` | condição de conexão invertida; sem checagem; checa só a primeira página; `SocketException` vira online; sempre online | todas mortas |
| `SharedPreferencesTransactionCache` | não apaga cache corrompido; aceita data sem fuso | mortas |
| `CryptoRepositoryImpl` | TTL ignorado; `<` → `<=`; chave do histórico sem o período | mortas |
| `HttpCoinGeckoDataSource` | sem o header da chave; perde o Retry-After | mortas |
| `CoinGeckoMapper` | aceita cotação negativa | morta |
| `TransactionsStore` | refresh com falha descarta os dados; refresh sem forçar o servidor; sem deduplicação | "sem deduplicação" sobreviveu; o teste novo "duas cargas iniciais simultâneas viram uma só" passou a matá-la |
| `StatementViewModel` | sem debounce; não cancela o timer; filtro não volta à página 1; `loadMore` sem guarda; relógio real | mortas |
| `DashboardViewModel` | recentes sem limite; não descarta resposta obsoleta; não grava preferência; período com um dia a mais; `== false` → `!= true` no aviso de bloqueio | mortas |
| `AppFormatters` | centavos sem zero à esquerda; hora em UTC | mortas |
| `MethodChannelDeviceSecurity` | `PlatformException` propaga | morta |
| `DashboardViewModel` (biometria) | aparelho sem bloqueio vira negado; pede autenticação também ao ocultar; negado devolve sucesso; sem autenticador bloqueia | todas mortas |
| `AesGcmCacheCipher` | falha do Keystore fica presa; aceita chave de qualquer tamanho | "qualquer tamanho" sobreviveu: o teste usava uma chave que nem era base64. Ganhou o caso "tamanho errado" e passou a matá-la |
| `SharedPreferencesTransactionCache` (cifra) | não descarta conteúdo adulterado; não apaga o cache antigo em texto puro; grava em texto puro | mortas |
| `FirebaseSettings` / `AppFlavor` | troca os apps dev e prod; `any` → `every` na checagem de campos; não normaliza o flavor; iOS com a chave do Android | mortas |

## O que ficou sem teste automatizado

- **Código nativo Kotlin/Swift**: exigiria teste instrumentado em aparelho. O lado Dart do canal é testado com mock.
- **`DeviceLocalAuthenticator` e `startCrashReporting`**: adaptadores finos sobre `local_auth` e Firebase, que precisam do aparelho. A regra que os usa (ViewModel, escolha do app Firebase) é testada com fakes; os adaptadores foram conferidos no emulador e no simulador. O Crashlytics recebeu um erro forçado de um build dev.
- **API real da CoinGecko**: a suíte não depende de rede nem de cota. O contrato HTTP é testado com `MockClient`.
- **Pixels dos gráficos**: golden tests são o próximo passo.
- **`AppDependencies.production`**: só monta as peças; é exercitado ao rodar o app e no build.

## Como rodar

```bash
fvm flutter test --coverage
```

```bash
fvm dart run tool/coverage_report.dart 70
```

```bash
fvm flutter test integration_test/app_flow_test.dart --flavor dev
```

O último precisa de emulador ou aparelho (no iOS, sem `--flavor`). No CI ele roda num emulador Android.
