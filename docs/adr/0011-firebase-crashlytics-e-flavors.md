# 0011 — Firebase Crashlytics e flavors dev/prod

**Status:** aceita (diferencial)

## Contexto

Em produção, um crash que só acontece num aparelho específico não chega ao time sem observabilidade. O enunciado lista Crashlytics/Sentry e flavors como diferenciais, e a vaga pede Firebase. Ao mesmo tempo, o enunciado proíbe chaves no código-fonte, e o repositório é público.

## Decisão

- **Projeto Firebase** `extrato-financeiro-flutter` (plano Spark, sem custo), sem Google Analytics e sem Gemini. Apps registrados: Android prod (`br.com.desafio.extrato_financeiro`), Android dev (`…extrato_financeiro.dev`) e iOS (`br.com.desafio.extratoFinanceiro`).
- **Configuração pelo `env.json`**, como a chave da CoinGecko: `FirebaseOptions` montado em Dart a partir de `--dart-define-from-file`. Não há `google-services.json`, `GoogleService-Info.plist` nem `firebase_options.dart` no Git. Esses identificadores não são segredo (o acesso é controlado no console), mas ficam fora do repositório pelo mesmo motivo das outras chaves, e trocar o projeto não exige mexer no código nativo.
- **Sem configuração, sem Firebase**: `startCrashReporting` devolve um `NoopCrashReporter` (Null Object, como o `UnavailableCryptoRepository`). Forks, testes e o CI sem secrets funcionam do mesmo jeito.
- **O que vai para o Crashlytics**: `FlutterError.onError` e `PlatformDispatcher.onError` como fatais, mais a chave customizada `flavor`. Nada de saldo, descrição, identificador de transação ou do usuário. Em debug, a coleta fica desligada.
- **Flavors no Android** (`productFlavors`): `dev` tem `applicationIdSuffix ".dev"` e nome "Extrato Dev", e convive no aparelho com o `prod`. O Dart lê o flavor por `appFlavor` e escolhe o app Firebase certo.
- **iOS sem schemes**: o flavor vem do `APP_FLAVOR` do `env.json`. Criar configurações e schemes por flavor no Xcode é trabalho manual no `project.pbxproj`; para o desafio, um app iOS no Firebase basta, e a chave `flavor` separa os relatórios.
- **Plugin Gradle do Crashlytics** aplicado para gerar o build ID, com o upload do mapping do R8 desligado: o código do app é Dart, e os símbolos do `--split-debug-info` vão pelo Firebase CLI.

## Alternativas descartadas

- **`flutterfire configure`** com `firebase_options.dart` e arquivos nativos versionados: é o caminho padrão e funciona, mas coloca chaves `AIza…` no repositório público e amarra o projeto Firebase ao código.
- **Sentry**: equivalente técnico. O Firebase ganhou porque a vaga pede Firebase e porque abre caminho para Remote Config, App Distribution e Performance no mesmo console.
- **Dois projetos Firebase (dev e prod)**: isolamento total, mas o dobro de console para um desafio. Um projeto com apps separados por flavor separa os relatórios do mesmo jeito.

## Consequências

- Stack traces de release chegam ofuscados. Para lê-los, envie os símbolos depois de cada build:
  `firebase crashlytics:symbols:upload --app=<FIREBASE_ANDROID_APP_ID_PROD> build/symbols`
- O log do Android mostra "Default FirebaseApp failed to initialize" na partida: é o `FirebaseInitProvider` procurando o `google-services.json`, que não existe de propósito. O Dart inicializa o Firebase logo em seguida.
- Testado: um build dev com erro forçado gerou o relatório, que foi enviado ao Crashlytics na abertura seguinte (log `Sending report through Google DataTransport`).
- O CI monta o `env.json` do flavor prod a partir de secrets opcionais (`FIREBASE_*`). Sem eles, o APK sai sem Crashlytics.
