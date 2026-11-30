# ADRs — registros de decisão

Cada ADR registra uma decisão: o contexto, o que foi escolhido, as alternativas descartadas e o preço pago.

| # | Decisão |
|---|---|
| [0001](0001-mvvm-e-camadas.md) | MVVM com camadas de domínio, dados e apresentação |
| [0002](0002-dinheiro-em-centavos.md) | Dinheiro em centavos (`int`) e arredondamento meio-para-par na fronteira |
| [0003](0003-utc-e-calendario-injetado.md) | Datas em UTC, calendário e relógio injetados |
| [0004](0004-so-concluida-entra-no-saldo.md) | Só transação concluída entra no saldo |
| [0005](0005-offline-first-e-cache.md) | Offline-first: sincroniza tudo, cache local e dados desatualizados |
| [0006](0006-gerencia-de-estado.md) | Gerência de estado com Provider + ChangeNotifier |
| [0007](0007-result-em-vez-de-excecoes.md) | `Result`/`Failure` em vez de exceções na apresentação |
| [0008](0008-backend-simulado-e-coingecko.md) | Backend simulado para o extrato, CoinGecko para a carteira cripto |
| [0009](0009-rede-retry-deduplicacao.md) | Retry com backoff e jitter, deduplicação e respostas obsoletas |
| [0010](0010-integracao-nativa.md) | Canal nativo Kotlin/Swift para checar o bloqueio de tela |
| [0011](0011-firebase-crashlytics-e-flavors.md) | Firebase Crashlytics e flavors dev/prod, configurados pelo `env.json` |
| [0012](0012-cache-cifrado-e-biometria.md) | Cache cifrado (AES-GCM, chave no Keystore/Keychain) e biometria para revelar o saldo |
