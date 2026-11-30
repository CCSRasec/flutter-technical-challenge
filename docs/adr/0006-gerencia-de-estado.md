# 0006 — Gerência de estado com Provider + ChangeNotifier

**Status:** aceita

## Contexto

O enunciado aceita Provider, Riverpod ou Bloc, com estados imutáveis e escolha justificada. A vaga cita Provider, GetX e Bloc.

## Decisão

**`ChangeNotifier` como ViewModel + `provider` para injeção e escuta.**

- Cada ViewModel expõe um **estado imutável** em `sealed class` (`StatementState`, `DashboardContent`, `CryptoState`, `TransactionsState`). A View faz `switch` exaustivo: se aparecer um estado novo, o compilador aponta a tela que não o trata.
- O estado é **substituído** a cada mudança, nunca alterado no lugar. As listas expostas são `List.unmodifiable`.
- `context.select` reconstrói só o pedaço que depende do valor (por exemplo, o `BalanceCard` só escuta `balanceHidden`).
- Os ViewModels do extrato e do dashboard vivem **acima das rotas** (na raiz). Por isso filtros, busca e posição de rolagem sobrevivem a ir para os detalhes e voltar, e a sair do extrato e abrir de novo.
- `TransactionsStore` é a fonte única. Os ViewModels escutam o store e derivam o que exibem.

## Por que não as outras

- **Bloc/Cubit**: excelente para rastreabilidade em time grande (eventos explícitos, `BlocObserver`). Aqui o fluxo é simples, e o Bloc somaria eventos e streams sem ganho real. Seria a minha escolha se o app crescesse para muitos fluxos com regras de transição complexas.
- **Riverpod**: compile-safe e sem `BuildContext`, mas exige mais conceito novo, e o Provider é o que a [documentação oficial de arquitetura do Flutter](https://docs.flutter.dev/app-architecture) usa para MVVM.
- **GetX**: junta estado, DI e rotas num só pacote "mágico", o que dificulta testar e prever rebuilds. Sei manter código GetX, mas não começaria um app novo com ele.

## Consequências

- Os ViewModels são classes Dart testadas sem widget (`fake_async` para o debounce).
- `notifyListeners` é grosseiro (avisa tudo). O `select` compensa onde importa.
