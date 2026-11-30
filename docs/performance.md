# Performance: como investigar lentidão e consumo de API

Este guia cobre duas perguntas: "a tela está travando?" e "o app está chamando a API demais?". Medir sempre em **modo profile** num aparelho real ou emulador. O modo debug é lento de propósito (JIT, asserts) e mascara o problema.

```bash
fvm flutter run --profile --flavor dev --dart-define-from-file=env.json
```

O terminal mostra a URL do DevTools. Abra no navegador ou pelo VS Code/Android Studio.

## Métricas que importam

| Métrica | Alvo | Onde ver |
|---|---|---|
| Tempo de frame (UI e raster) | < 16 ms a 60 Hz (< 8 ms a 120 Hz) | DevTools → Performance |
| Frames com jank | perto de 0% ao rolar o extrato | DevTools → Performance |
| Rebuilds por interação | só o widget que mudou | DevTools → Performance → *Track widget rebuilds* |
| Chamadas por endpoint por minuto | dentro do limite do plano (CoinGecko Demo: cerca de 30/min) | DevTools → Network |
| Taxa de 429 | 0 em uso normal | DevTools → Network (status) |
| Tempo até o primeiro dado na tela | cache: imediato; rede: o tempo da sincronização | DevTools → Timeline + logs |
| Memória ao rolar o extrato inteiro | estável, sem crescer a cada página | DevTools → Memory |
| Tamanho do APK | acompanhar a cada dependência nova | `flutter build apk --analyze-size` + DevTools → App Size |

## Roteiro com o DevTools

### 1. Tela travando (jank)

1. **Performance**: grave enquanto rola o extrato ou troca o período do dashboard.
2. Barra vermelha na thread **UI** indica trabalho demais no Dart (build, layout, cálculo). Barra vermelha na thread **Raster** indica pintura cara (sombra, `Opacity`, `saveLayer`, imagem grande).
3. Clique no frame lento e veja a árvore de eventos. O que mais aparece é `build` de widget grande ou cálculo pesado.
4. Ative **Track widget rebuilds** e repita a ação. Se o dashboard inteiro reconstrói quando só o saldo muda, falta um `context.select` ou um widget `const`.
5. **CPU Profiler**: grave a mesma ação e ordene por *self time*. Se aparecer `TransactionFilter.apply` ou `TransactionCalculator`, o próximo passo é memoizar ou levar o cálculo para um isolate (`compute`).

### 2. Consumo excessivo da API

1. **Network**: filtre por `api.coingecko.com`. Abra e feche o dashboard, puxe para atualizar, volte do extrato.
2. Conte as chamadas. O esperado: uma de `/simple/price` e uma de `/market_chart` por minuto, no máximo (TTL de 1 min). Duas iguais em sequência indicam falha de deduplicação.
3. Veja os status. Uma sequência de 429 mostra que o backoff não está sendo respeitado.
4. Confira o header `Retry-After` da resposta 429 e o intervalo até a próxima tentativa.

### 3. Memória

1. **Memory**: tire um snapshot antes de abrir o extrato e outro depois de rolar até o fim e voltar.
2. Instâncias de `StatementViewModel` ou `ScrollController` que só aumentam indicam listener não removido (`dispose`).

### Ferramentas nativas, quando o problema não é Dart

- **Android Studio → Profiler**: CPU, memória e rede do processo inteiro. Útil para canal nativo, plugins e GC.
- **Xcode → Instruments**: Time Profiler e Allocations no iOS.
- **Perfetto** (`flutter run --profile --trace-systrace`): linha do tempo do sistema junto com a do Flutter.

## O que o app já faz para não ter o problema

| Risco | Mitigação | Onde |
|---|---|---|
| Lista longa travando | `ListView.builder` (só constrói o que está na tela), 20 itens por página, `ValueKey` por item | `statement_page.dart` |
| Rebuild em cascata | `context.select` por campo, estados imutáveis, widgets `const` | páginas e cards |
| Busca recalculando a cada tecla | debounce de 400 ms | `StatementViewModel` |
| Chamadas duplicadas | `InFlight` (mesma chave = mesma `Future`) | `core/network/in_flight.dart` |
| Martelar a API | TTL de 1 min na cotação, cache de 5 min no extrato | repositórios |
| 429 em cascata | backoff exponencial com jitter, teto de 8 s, `Retry-After` respeitado | `RetryPolicy` |
| Resposta velha sobrescrevendo nova | contador de requisição descarta resposta obsoleta | `DashboardViewModel._cryptoRequest` |
| Tela branca sem rede | cache local mostrado na hora, com aviso de desatualizado | `TransactionRepositoryImpl` |

## Próximos passos se a medição apontar problema

- **Firebase Performance Monitoring** para tempo de rede e de tela em produção, por versão e aparelho. O Firebase já está no projeto ([ADR 0011](adr/0011-firebase-crashlytics-e-flavors.md)).
- **Isolate** (`compute`) para filtrar e agrupar históricos grandes fora da thread de UI.
- **Sincronização incremental** em vez de baixar o histórico inteiro ([ADR 0005](adr/0005-offline-first-e-cache.md)).
- **Contadores próprios** por endpoint (chamadas, 429, latência), enviados como chaves customizadas ou métricas.
