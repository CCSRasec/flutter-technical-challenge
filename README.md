# Extrato Financeiro — desafio Flutter

App de extrato e gestão financeira: saldo com opção de ocultar, resumo do período com gráfico, extrato com filtros combinados, busca e scroll infinito, detalhes por rota nomeada e uma carteira cripto avaliada com cotações reais da CoinGecko. Funciona offline com cache e avisa quando os dados podem estar desatualizados.

## Pré-requisitos

| Ferramenta | Versão |
|---|---|
| Flutter | **3.50.1** (stable), fixado em `.fvmrc` |
| Dart | 3.14.0 (null safety) |
| FVM | recomendado (`fvm install` lê o `.fvmrc`) |
| Android | SDK com API mínima do Flutter 3.50; JDK 17 |
| iOS | Xcode compatível com Flutter 3.50 (opcional) |

Sem FVM, troque `fvm flutter` por `flutter` nos comandos abaixo (com a mesma versão).

## Configuração de ambiente

A chave da CoinGecko **não** fica no código. Copie o exemplo e preencha:

```bash
cp env.example.json env.json
```

```json
{
  "COINGECKO_API_KEY": "sua-chave-demo",
  "BACKEND_FAILURE_RATE": "0"
}
```

- `env.json` está no `.gitignore`.
- **Sem chave**, o app funciona normalmente e só o card da carteira cripto avisa que as cotações estão indisponíveis.
- `BACKEND_FAILURE_RATE` (0 a 1) faz o backend simulado falhar de propósito (sem conexão, 429 com Retry-After, 503). Use `0.3` para demonstrar retry, cache e o aviso de desatualizado.
- Chave Demo gratuita: https://www.coingecko.com/en/api (o app usa o header `x-cg-demo-api-key`).

## Como rodar

```bash
fvm flutter pub get
```

```bash
fvm flutter run --dart-define-from-file=env.json
```

Sem `env.json`, rode só `fvm flutter run` (modo degradado da carteira cripto).

## Testes e cobertura

```bash
fvm flutter test --coverage
```

```bash
fvm dart run tool/coverage_report.dart 70
```

O segundo comando resume a cobertura por camada em `coverage/summary.md` e falha se domínio + ViewModels ficarem abaixo de 70%. Para HTML, com `lcov` instalado: `genhtml coverage/lcov.info -o coverage/html`.

Teste de integração (precisa de emulador ou aparelho conectado):

```bash
fvm flutter test integration_test/app_flow_test.dart
```

### Resultado atual

- **255 testes** unitários e de widget passando, determinísticos com `TZ=UTC`, `TZ=Asia/Tokyo` e no fuso local.
- Cobertura: domínio **92,5%**, ViewModels **98,1%**, domínio + ViewModels **95,9%**, total **93,8%**.
- Testes de regra de negócio validados com **mutação manual**: um sobrevivente real virou teste novo e um era equivalente. Estratégia, casos de borda, mutações e o que ficou sem teste em [docs/testes.md](docs/testes.md).

## CI

**GitHub Actions** ([.github/workflows/ci.yml](.github/workflows/ci.yml)), em todo push na `main` e em pull requests:

| Job | Passos |
|---|---|
| Análise, testes e cobertura | `pub get` → `dart format --set-exit-if-changed` → `flutter analyze` → `flutter test --coverage` → cobertura mínima de 70% (resumo publicado no job) → artefato `cobertura` |
| APK release ofuscado | `flutter build apk --release --obfuscate --split-debug-info` → artefatos `app-release-apk` e `simbolos-debug` |
| Teste de integração | `integration_test/` num emulador Android (API 34) |

A chave da CoinGecko no build do CI é opcional: cadastre o secret `COINGECKO_API_KEY` no repositório. Sem ele, o APK sai em modo degradado da carteira cripto. Em repositório público, os runners padrão do GitHub não têm custo.

**Mesma pipeline na máquina**, sem depender do GitHub:

```bash
scripts/ci.sh
```

Use `--skip-build` para pular o APK.

## APK de release

```bash
fvm flutter build apk --release --obfuscate --split-debug-info=build/symbols --dart-define-from-file=env.json
```

- Saída: `build/app/outputs/flutter-apk/app-release.apk`.
- Os símbolos ficam em `build/symbols/` (não versionados) e servem para ler stack traces ofuscados: `flutter symbolize -i <stack> -d build/symbols/app.android-arm64.symbols`.
- O APK é assinado com a chave de debug (é para QA interno). Para loja, configure um `signingConfig` de release.
- O aviso "unobfuscated DWARF debugging information" do build se refere à biblioteca intermediária: o Gradle remove as seções de debug antes de empacotar. Conferido no APK gerado: o `libapp.so` não tem seções `.debug*` e não contém nomes de classe do app em texto (por exemplo, `TransactionRepositoryImpl`).
- Se o build falhar com `package dev.flutter.plugins.integration_test does not exist`, o `GeneratedPluginRegistrant` ficou de uma execução de teste: rode `fvm flutter clean` e gere de novo.

## Arquitetura

MVVM com camadas por feature. Detalhes, diagrama e fluxo de dados em [ADR 0001](docs/adr/0001-mvvm-e-camadas.md).

```
lib/
  app/         composition root (dependencies.dart), rotas nomeadas, tema claro/escuro
  core/        Money, DecimalToCents, Result/Failure, DateRange, LocalCalendar,
               RetryPolicy, InFlight, guardRemote, formatação pt-BR, canal nativo
  features/
    transactions/  domain (entidades, calculadora, filtro, agrupador, contrato)
                   data (backend simulado, cache, DTO, mapper, repositório)
                   presentation (TransactionsStore, extrato, detalhes, widgets)
    crypto/        domain (carteira, avaliação) · data (CoinGecko HTTP, DTO, mapper, repositório)
    dashboard/     presentation (DashboardViewModel, página, cards, gráficos)
```

```mermaid
flowchart LR
  View -->|ações| ViewModel
  ViewModel -->|estado imutável| View
  ViewModel --> Store[TransactionsStore\nfonte única]
  Store --> Repo[(TransactionRepository)]
  Repo --> Cache[(Cache local)]
  Repo --> Backend[(Backend simulado)]
  ViewModel --> Crypto[(CryptoRepository)] --> CoinGecko[(CoinGecko HTTPS)]
```

## Decisões (ADRs)

| Tema | Resumo | ADR |
|---|---|---|
| Camadas | MVVM, domínio sem Flutter, DI por construtor + Provider | [0001](docs/adr/0001-mvvm-e-camadas.md) |
| Dinheiro | Centavos em `int`; `double` da API vira centavos com meio-para-par, num só lugar | [0002](docs/adr/0002-dinheiro-em-centavos.md) |
| Datas | UTC; calendário e relógio injetados; períodos meio-abertos | [0003](docs/adr/0003-utc-e-calendario-injetado.md) |
| Saldo | Só concluída conta | [0004](docs/adr/0004-so-concluida-entra-no-saldo.md) |
| Cache | Offline-first: sincroniza tudo, cache de 5 min, fallback desatualizado | [0005](docs/adr/0005-offline-first-e-cache.md) |
| Estado | Provider + ChangeNotifier, estados `sealed` imutáveis | [0006](docs/adr/0006-gerencia-de-estado.md) |
| Erros | `Result`/`Failure`; repositório é a fronteira | [0007](docs/adr/0007-result-em-vez-de-excecoes.md) |
| Integração | Backend simulado + CoinGecko; modo degradado sem chave | [0008](docs/adr/0008-backend-simulado-e-coingecko.md) |
| Rede | Retry com backoff e jitter, Retry-After, deduplicação, respostas obsoletas | [0009](docs/adr/0009-rede-retry-deduplicacao.md) |
| Nativo | MethodChannel Kotlin/Swift: aviso de aparelho sem bloqueio | [0010](docs/adr/0010-integracao-nativa.md) |

## Segurança

- **Segredos:** chave só via `--dart-define-from-file`, com `env.json` ignorado e `env.example.json` versionado. `dart-define` não é cofre: em produção, a CoinGecko ficaria atrás de um backend próprio.
- **Transporte:** só HTTPS. O cliente da CoinGecko recusa URL sem HTTPS, e o Android tem `usesCleartextTraffic="false"`.
- **Logs:** o app não registra payloads. Mensagens de erro de parsing levam só o id da transação, nunca valores.
- **Validação:** DTO confere tipos com pattern matching, mapper usa lista branca, data sem fuso é rejeitada, cache passa pelo mesmo mapper, busca é normalizada e limitada a 50 caracteres, período personalizado é validado e argumento de rota inválido cai em "não encontrada".
- **Backup:** `android:allowBackup="false"`, para o cache não ir para o backup do Google.
- **Release:** `--obfuscate --split-debug-info`.
- **Aparelho:** aviso quando não há bloqueio de tela (canal nativo).
- **Armazenamento:** o cache usa `SharedPreferences` sem criptografia porque os dados são fictícios. Com dados reais, seria um banco criptografado com a chave no Keystore/Keychain.

## Limitações conhecidas

- Sincronizar o histórico inteiro não escala para centenas de milhares de transações. A evolução é uma janela + saldo de abertura + sincronização incremental ([ADR 0005](docs/adr/0005-offline-first-e-cache.md)).
- O backend simulado gera datas relativas à abertura do app: a cada abertura, as datas "andam".
- Limite da CoinGecko (plano Demo, cerca de 30 chamadas/min e cota mensal; confira a página de preços): mitigado com TTL de 1 min, deduplicação e backoff, mas um uso intenso ainda pode receber 429, que aparece como "Muitas requisições".
- O `http` não cancela requisições em andamento: respostas obsoletas são descartadas no ViewModel.
- O teste de integração foi executado localmente num emulador Android (API 37) e num simulador iPhone 17 (iOS 27); no CI, roda num emulador Android.
- Sem flavors, Crashlytics/Sentry, biometria, certificate pinning e golden tests (diferenciais não obrigatórios; ver evolução).

## Evolução para produção

1. Backend próprio (proxy da CoinGecko, saldo de abertura, sincronização incremental).
2. Flavors dev/prod com Firebase separado (Crashlytics, Remote Config para feature flags, App Distribution para QA).
3. Banco local criptografado, biometria (`local_auth`) para revelar o saldo, certificate pinning.
4. Observabilidade: contagem de chamadas por endpoint e taxa de 429, tempo de sincronização.
5. Time maior: pacotes por feature (workspaces), design system com `ThemeExtension`, contratos de API versionados, CODEOWNERS e CI obrigatório no PR.

## Checklist do enunciado

### Requisitos funcionais

| Requisito | Onde | ✓ |
|---|---|---|
| Saldo disponível com ocultar/exibir, preferência mantida entre sessões | `BalanceCard`, `DashboardViewModel.toggleBalanceVisibility`, `SharedPreferencesUserPreferences` | ✅ |
| Total de entradas e saídas do período selecionado | `PeriodSummaryCard` (7/30/90 dias), `TransactionCalculator.summarize` | ✅ |
| Visualização da evolução (gráfico) | `IncomeExpenseBarChart` (barras por dia/semana) + `Sparkline` do BTC | ✅ |
| Transações recentes com acesso ao extrato | `DashboardPage` (5 últimas + "Ver extrato") | ✅ |
| Lista com descrição, data, valor e status | `TransactionTile` | ✅ |
| Entrada/saída sem depender só de cor | ícone ↙/↗, sinal +/−, texto no `Semantics` | ✅ |
| Filtros combinados por tipo, status e período (incl. personalizado) | `StatementFilterBar`, `TransactionFilter`, `PeriodChoice` | ✅ |
| Busca por descrição com debounce | `StatementViewModel.onSearchChanged` (400 ms) | ✅ |
| Paginação (scroll infinito) | `ListView.builder` + `_LoadMoreTrigger` (20 por vez); cursor no backend | ✅ |
| Agrupamento por data | `TransactionGrouper.byDay` + cabeçalhos "Hoje", "Ontem"… | ✅ |
| Filtros e posição preservados ao navegar e voltar | `StatementViewModel` acima das rotas, `scrollOffset` restaurado | ✅ |
| Detalhes por rota nomeada | `AppRoutes.transactionDetails` (`/transacao`) | ✅ |
| Identificador, descrição, valor, data/hora, tipo, status, metadados | `TransactionDetailsPage` | ✅ |
| Copiar o identificador | botão "Copiar identificador" + snackbar | ✅ |
| API e/ou backend simulado, mapeamento documentado | ADR 0008 (tabela de mapeamento) | ✅ |
| Carregamento, pull-to-refresh, vazio, erro com retry, sem conexão | `LoadingView`, `RefreshIndicator`, `EmptyView`, `FailureView` | ✅ |
| Cache local com aviso de desatualizado | `SharedPreferencesTransactionCache`, `StaleBanner` | ✅ |
| Deduplicação, requisições obsoletas, 429 com backoff | `InFlight`, `_cryptoRequest`, debounce, `RetryPolicy` | ✅ |
| Consistência a partir de fonte única | `TransactionsStore` + `TransactionCalculator` | ✅ |

### Requisitos técnicos

| Requisito | Onde | ✓ |
|---|---|---|
| Flutter estável, null safety, versão no README | 3.50.1 / Dart 3.14 | ✅ |
| MVVM com apresentação, domínio e dados separados | ADR 0001 | ✅ |
| DI e inversão de dependência | `AppDependencies` + contratos abstratos | ✅ |
| Gerência de estado imutável e justificada | ADR 0006 | ✅ |
| Erros tipados, sem exceção crua na UI | ADR 0007 | ✅ |
| Lint rigoroso, zero warnings | `analysis_options.yaml` (strict-casts/inference/raw-types); `flutter analyze` limpo | ✅ |
| Sem `double` para dinheiro; moeda e data em pt-BR (`intl`) | `Money`, `AppFormatters` | ✅ |
| Cálculos no domínio, testados com bordas (zero, volume, arredondamento, fuso) | `test/features/transactions/domain`, `decimal_to_cents_test`, `crypto_valuation_test` | ✅ |
| Datas em UTC, exibidas no fuso local | ADR 0003 | ✅ |
| Sem credenciais no código; exemplo versionado | `env.example.json`, `.gitignore` | ✅ |
| Só HTTPS; sem dados sensíveis em log | `HttpCoinGeckoDataSource`, manifesto | ✅ |
| Validação de entrada e parsing defensivo | DTOs, mappers, filtro, rota | ✅ |
| Build release com `--obfuscate` e `--split-debug-info` | `scripts/ci.sh`, seção APK | ✅ |
| Testes unitários (domínio, ViewModels, repositórios com mocks) | `test/` (fakes, `MockClient`) | ✅ |
| Testes de widget (carregando, vazio, erro) | `test/widget/` | ✅ |
| Teste de integração do fluxo principal | `integration_test/app_flow_test.dart` | ✅ |
| Cobertura ≥ 70% em domínio e ViewModel, com relatório | 95,9%; `coverage/summary.md` | ✅ |
| Listas performáticas | `ListView.builder`, `const`, `context.select` | ✅ |
| Acessibilidade (semântica, contraste, escala de fonte) e tema claro/escuro | `test/widget/accessibility_test.dart` (2× fonte, `textContrastGuideline`, tap target) | ✅ |
| Pipeline de CI | `.github/workflows/ci.yml` (análise, testes, cobertura, build, integração) + `scripts/ci.sh` local | ✅ |

### Entregáveis

| Entregável | Situação |
|---|---|
| Repositório Git público com commits coesos | histórico em Conventional Commits, um contexto por commit |
| APK de release | gerado localmente (`build/app/outputs/flutter-apk/app-release.apk`) |
| README | este arquivo |
| ADRs (camadas, fluxo, estado, cache, erros, trade-offs) | `docs/adr/` |
| Testes e relatório de cobertura | `test/`, `integration_test/`, [docs/testes.md](docs/testes.md); relatório em `coverage/` (artefato do CI) |
| CI versionada | `.github/workflows/ci.yml` |
