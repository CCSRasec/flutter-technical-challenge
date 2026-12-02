# Extrato Financeiro — desafio Flutter

App de extrato e gestão financeira: saldo com opção de ocultar (revelar pede biometria), resumo do período com gráfico, extrato com filtros combinados, busca e scroll infinito, detalhes por rota nomeada e uma carteira cripto avaliada com cotações reais da CoinGecko. Funciona offline com cache cifrado e avisa quando os dados podem estar desatualizados. Crashes vão para o Firebase Crashlytics, com flavors dev e prod.

## Pré-requisitos

| Ferramenta | Versão |
|---|---|
| Flutter | **3.50.1** (stable), fixado em `.fvmrc` |
| Dart | 3.14.0 (null safety) |
| FVM | recomendado (`fvm install` lê o `.fvmrc`) |
| Android | SDK com API mínima do Flutter 3.50; JDK 21 (o do Android Studio) |
| iOS | Xcode compatível com Flutter 3.50 (opcional) |

Sem FVM, troque `fvm flutter` por `flutter` nos comandos abaixo (com a mesma versão).

## Configuração de ambiente

Nenhuma chave fica no código. Copie o exemplo e preencha o que tiver:

```bash
cp env.example.json env.json
```

| Chave | Para quê | Sem ela |
|---|---|---|
| `APP_FLAVOR` | `dev` ou `prod`. No Android vale o `--flavor`; esta chave é usada no iOS | `dev` |
| `COINGECKO_API_KEY` | Chave Demo da CoinGecko (header `x-cg-demo-api-key`). Grátis em https://www.coingecko.com/en/api | Card da carteira cripto avisa que as cotações estão indisponíveis |
| `BACKEND_FAILURE_RATE` | 0 a 1: o backend simulado falha de propósito (sem conexão, 429 com Retry-After, 503). Use `0.3` para ver retry, cache e o aviso de desatualizado | `0` |
| `FIREBASE_PROJECT_ID`, `FIREBASE_MESSAGING_SENDER_ID` | Projeto Firebase | App roda sem Crashlytics |
| `FIREBASE_ANDROID_API_KEY`, `FIREBASE_ANDROID_APP_ID_PROD`, `FIREBASE_ANDROID_APP_ID_DEV` | Apps Android (um por flavor) | Idem, no Android |
| `FIREBASE_IOS_API_KEY`, `FIREBASE_IOS_APP_ID`, `FIREBASE_IOS_BUNDLE_ID` | App iOS | Idem, no iOS |

- `env.json` está no `.gitignore`.
- Os valores do Firebase estão em **Configurações do projeto → Seus apps** (app ID) e no Google Cloud em **APIs e serviços → Credenciais** (chaves Android e iOS criadas pelo Firebase). Não há `google-services.json` nem `GoogleService-Info.plist` no projeto: o Dart monta o `FirebaseOptions` a partir do `env.json` ([ADR 0011](docs/adr/0011-firebase-crashlytics-e-flavors.md)).

## Como rodar

```bash
fvm flutter pub get
```

Android, com flavor (`dev` instala "Extrato Dev" ao lado do `prod`):

```bash
fvm flutter run --flavor dev --dart-define-from-file=env.json
```

iOS (sem schemes por flavor; o flavor vem do `APP_FLAVOR`):

```bash
fvm flutter run --dart-define-from-file=env.json
```

Sem `env.json`, o app roda sem cotações e sem Crashlytics. No Android o `--flavor` é obrigatório.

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
fvm flutter test integration_test/app_flow_test.dart --flavor dev
```

No iOS, sem o `--flavor`.

### Resultado atual

- **285 testes** unitários e de widget passando, determinísticos com `TZ=UTC`, `TZ=Asia/Tokyo` e no fuso local.
- Cobertura: domínio **91,0%**, ViewModels **98,1%**, domínio + ViewModels **95,4%**, total **92,5%**.
- Testes de regra de negócio validados com **mutação manual**: dois sobreviventes reais viraram testes novos e um era equivalente. Estratégia, casos de borda, mutações e o que ficou sem teste em [docs/testes.md](docs/testes.md).

## CI

**GitHub Actions** ([.github/workflows/ci.yml](.github/workflows/ci.yml)), em todo push na `main` e em pull requests:

| Job | Passos |
|---|---|
| Análise, testes e cobertura | `pub get` → `dart format --set-exit-if-changed` → `flutter analyze` → `flutter test --coverage` → cobertura mínima de 70% (resumo publicado no job) → artefato `cobertura` |
| APK release ofuscado | `flutter build apk --flavor prod --release --obfuscate --split-debug-info` → artefatos `app-release-apk` e `simbolos-debug` |
| Teste de integração | `integration_test/` num emulador Android (API 34) |

O job de build monta o `env.json` do flavor prod a partir de secrets do repositório: `COINGECKO_API_KEY` (cotações) e `FIREBASE_PROJECT_ID`, `FIREBASE_MESSAGING_SENDER_ID`, `FIREBASE_ANDROID_API_KEY` e `FIREBASE_ANDROID_APP_ID_PROD` (Crashlytics). Todos são opcionais: sem eles, o APK sai sem cotações e sem Crashlytics. Em repositório público, os runners padrão do GitHub não têm custo.

**Mesma pipeline na máquina**, sem depender do GitHub:

```bash
scripts/ci.sh
```

Use `--skip-build` para pular o APK.

## APK de release

**Download pronto:** [Releases](https://github.com/CCSRasec/flutter-technical-challenge/releases/latest) (`app-prod-release.apk`, gerado pelo CI, com o SHA-256 nas notas da versão).

Para gerar localmente:

```bash
fvm flutter build apk --flavor prod --release --obfuscate --split-debug-info=build/symbols --dart-define-from-file=env.json
```

- Saída: `build/app/outputs/flutter-apk/app-prod-release.apk` (troque `prod` por `dev` para o app de testes).
- Os símbolos ficam em `build/symbols/` (não versionados) e servem para ler stack traces ofuscados: `flutter symbolize -i <stack> -d build/symbols/app.android-arm64.symbols`.
- Para o Crashlytics mostrar o stack trace legível, envie os símbolos depois do build: `firebase crashlytics:symbols:upload --app=<FIREBASE_ANDROID_APP_ID_PROD> build/symbols`.
- O APK é assinado com a chave de debug (é para QA interno). Para loja, configure um `signingConfig` de release.
- O aviso "unobfuscated DWARF debugging information" do build se refere à biblioteca intermediária: o Gradle remove as seções de debug antes de empacotar. Conferido no APK gerado: o `libapp.so` não tem seções `.debug*` e não contém nomes de classe do app em texto (por exemplo, `TransactionRepositoryImpl`).
- Se o build falhar com `package dev.flutter.plugins.integration_test does not exist`, o `GeneratedPluginRegistrant` ficou de uma execução de teste: rode `fvm flutter clean` e gere de novo.

## Arquitetura

MVVM com camadas por feature. Detalhes, diagrama e fluxo de dados em [ADR 0001](docs/adr/0001-mvvm-e-camadas.md).

```
lib/
  app/         composition root (dependencies.dart), config por flavor, Crashlytics,
               rotas nomeadas, tema claro/escuro
  core/        Money, DecimalToCents, Result/Failure, DateRange, LocalCalendar,
               RetryPolicy, InFlight, guardRemote, formatação pt-BR, canal nativo,
               biometria, cifra do cache, CrashReporter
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
| Observabilidade | Firebase Crashlytics, flavors dev/prod, config pelo `env.json` | [0011](docs/adr/0011-firebase-crashlytics-e-flavors.md) |
| Dados locais | Cache AES-256-GCM com chave no Keystore/Keychain; biometria para revelar o saldo | [0012](docs/adr/0012-cache-cifrado-e-biometria.md) |

Como investigar lentidão e consumo de API com o DevTools: [docs/performance.md](docs/performance.md).

## Segurança

- **Segredos:** chaves (CoinGecko e Firebase) só via `--dart-define-from-file`, com `env.json` ignorado e `env.example.json` versionado. No CI, vêm de secrets do repositório. `dart-define` não é cofre: em produção, a CoinGecko ficaria atrás de um backend próprio.
- **Transporte:** só HTTPS. O cliente da CoinGecko recusa URL sem HTTPS, e o Android tem `usesCleartextTraffic="false"`.
- **Logs e crashes:** o app não registra payloads. Mensagens de erro de parsing levam só o id da transação, nunca valores. O Crashlytics recebe erro, stack trace e o flavor, sem dado do usuário, e fica desligado em debug.
- **Validação:** DTO confere tipos com pattern matching, mapper usa lista branca, data sem fuso é rejeitada, cache passa pelo mesmo mapper, busca é normalizada e limitada a 50 caracteres, período personalizado é validado e argumento de rota inválido cai em "não encontrada".
- **Backup:** `android:allowBackup="false"`, para o cache não ir para o backup do Google.
- **Release:** `--obfuscate --split-debug-info`.
- **Aparelho:** aviso quando não há bloqueio de tela (canal nativo).
- **Saldo:** revelar pede biometria ou a senha do aparelho (`local_auth`).
- **Armazenamento:** o cache do extrato é cifrado com AES-256-GCM, com a chave no Keystore (Android) ou Keychain (iOS). Conteúdo adulterado é descartado.

## Limitações conhecidas

- Sincronizar o histórico inteiro não escala para centenas de milhares de transações. A evolução é uma janela + saldo de abertura + sincronização incremental ([ADR 0005](docs/adr/0005-offline-first-e-cache.md)).
- O backend simulado gera datas relativas à abertura do app: a cada abertura, as datas "andam".
- O backend simulado roda dentro do app; para o modo avião ter efeito no extrato, ele confere a conexão real abrindo um socket com o host da CoinGecko ([ADR 0008](docs/adr/0008-backend-simulado-e-coingecko.md)).
- Limite da CoinGecko (plano Demo, cerca de 30 chamadas/min e cota mensal; confira a página de preços): mitigado com TTL de 1 min, deduplicação e backoff, mas um uso intenso ainda pode receber 429, que aparece como "Muitas requisições".
- O `http` não cancela requisições em andamento: respostas obsoletas são descartadas no ViewModel.
- O teste de integração foi executado localmente num emulador Android (API 37) e num simulador iPhone 17 (iOS 27); no CI, roda num emulador Android.
- iOS sem schemes por flavor: um app iOS no Firebase, e o flavor vem do `env.json` ([ADR 0011](docs/adr/0011-firebase-crashlytics-e-flavors.md)).
- Sem certificate pinning e sem golden tests (diferenciais não obrigatórios; ver evolução).

## Evolução para produção

1. Backend próprio (proxy da CoinGecko, saldo de abertura, sincronização incremental).
2. No Firebase que já existe: Remote Config para feature flags, App Distribution para QA, Performance Monitoring e App Check.
3. Certificate pinning e schemes por flavor no iOS.
4. Observabilidade: contagem de chamadas por endpoint e taxa de 429, tempo de sincronização ([docs/performance.md](docs/performance.md)).
5. Time maior: pacotes por feature (workspaces), design system com `ThemeExtension`, contratos de API versionados, CODEOWNERS e CI obrigatório no PR.

## Uso de IA

Usei o Claude Code (Anthropic) como assistente de desenvolvimento ao longo do desafio, principalmente para acelerar a escrita de código, testes e documentação.

Ficaram comigo: o escopo (atender o enunciado e os requisitos da vaga), as decisões de arquitetura e trade-offs registradas nos ADRs, a escolha de integrações (CoinGecko, Firebase, biometria), a organização do histórico em commits por contexto e a revisão do que entrou no repositório.

Como validei o que foi gerado:

- testes unitários, de widget e de integração, rodando em três fusos horários;
- mutação manual nas regras de negócio, para confirmar que os testes pegam o erro; os mutantes que sobreviveram viraram testes novos;
- execução real em emulador Android e simulador iOS, incluindo envio de crash ao Crashlytics;
- CI no GitHub Actions; falhas foram reproduzidas localmente antes da correção.

## Checklist do enunciado

### Requisitos funcionais

| Requisito | Onde | ✓ |
|---|---|---|
| Saldo disponível com ocultar/exibir, preferência mantida entre sessões | `BalanceCard`, `DashboardViewModel.toggleBalanceVisibility` (revelar pede biometria), `SharedPreferencesUserPreferences` | ✅ |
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
| Cache local com aviso de desatualizado | `SharedPreferencesTransactionCache` (cifrado), `StaleBanner` | ✅ |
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
| Só HTTPS; sem dados sensíveis em log | `HttpCoinGeckoDataSource`, manifesto, `CrashReporter` | ✅ |
| Dado sensível em armazenamento seguro | `AesGcmCacheCipher` + `SecureStorageKeyStore` (ADR 0012) | ✅ |
| Validação de entrada e parsing defensivo | DTOs, mappers, filtro, rota | ✅ |
| Build release com `--obfuscate` e `--split-debug-info` | `scripts/ci.sh`, seção APK | ✅ |
| Testes unitários (domínio, ViewModels, repositórios com mocks) | `test/` (fakes, `MockClient`) | ✅ |
| Testes de widget (carregando, vazio, erro) | `test/widget/` | ✅ |
| Teste de integração do fluxo principal | `integration_test/app_flow_test.dart` | ✅ |
| Cobertura ≥ 70% em domínio e ViewModel, com relatório | 95,4%; `coverage/summary.md` | ✅ |
| Listas performáticas | `ListView.builder`, `const`, `context.select` | ✅ |
| Acessibilidade (semântica, contraste, escala de fonte) e tema claro/escuro | `test/widget/accessibility_test.dart` (2× fonte, `textContrastGuideline`, tap target) | ✅ |
| Pipeline de CI | `.github/workflows/ci.yml` (análise, testes, cobertura, build, integração) + `scripts/ci.sh` local | ✅ |

### Diferenciais

| Diferencial | Onde | ✓ |
|---|---|---|
| Flavors dev/prod | `productFlavors` no Android, `AppFlavor` no Dart (ADR 0011) | ✅ |
| Biometria para exibir o saldo | `DeviceLocalAuthenticator` (`local_auth`), ADR 0012 | ✅ |
| Observabilidade (Crashlytics) | `startCrashReporting`, `CrashlyticsReporter` (ADR 0011) | ✅ |
| Internacionalização | textos em pt-BR; datas e moeda pelo `intl`, sem arquivos ARB | parcial |
| Certificate pinning | — (evolução) | — |
| Golden tests | — (evolução) | — |

### Entregáveis

| Entregável | Situação |
|---|---|
| Repositório Git público com commits coesos | histórico em Conventional Commits, um contexto por commit |
| APK de release | [Releases do GitHub](https://github.com/CCSRasec/flutter-technical-challenge/releases/latest); também é artefato `app-release-apk` de cada execução do CI, ou local (`build/app/outputs/flutter-apk/app-prod-release.apk`) |
| README | este arquivo |
| ADRs (camadas, fluxo, estado, cache, erros, trade-offs) | `docs/adr/` |
| Testes e relatório de cobertura | `test/`, `integration_test/`, [docs/testes.md](docs/testes.md); relatório em `coverage/` (artefato do CI) |
| CI versionada | `.github/workflows/ci.yml` |
