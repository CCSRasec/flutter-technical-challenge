# 0001 — MVVM com camadas de domínio, dados e apresentação

**Status:** aceita

## Contexto

O enunciado pede MVVM com separação clara entre apresentação (View e ViewModel), domínio (entidades, casos de uso e contratos) e dados (datasources, DTOs e mappers), além de inversão de dependência.

## Decisão

Organização por feature, com três camadas dentro de cada uma:

```
lib/
  app/            composition root (dependencies.dart), rotas, tema
  core/           Money, Result/Failure, tempo, rede (retry, in-flight), formatação
  features/
    transactions/ domain · data · presentation
    crypto/       domain · data
    dashboard/    presentation
```

### Diagrama de camadas

```mermaid
flowchart TD
  subgraph Apresentação
    V[Views: DashboardPage, StatementPage, TransactionDetailsPage]
    VM[ViewModels: DashboardViewModel, StatementViewModel]
    S[TransactionsStore: fonte única de verdade]
  end
  subgraph Domínio
    E[Entidades: Transaction, TransactionSnapshot, CryptoWallet]
    SV[Serviços: TransactionCalculator, TransactionFilter, TransactionGrouper, CryptoValuation]
    RC[Contratos: TransactionRepository, CryptoRepository]
  end
  subgraph Dados
    RI[TransactionRepositoryImpl, CryptoRepositoryImpl]
    DS[Datasources: SimulatedTransactionBackend, SharedPreferencesTransactionCache, HttpCoinGeckoDataSource]
    M[DTOs e mappers]
  end
  V --> VM --> S --> RC
  VM --> SV
  RI -. implementa .-> RC
  RI --> DS
  RI --> M
```

A seta sempre aponta para dentro: o domínio não importa nada de Flutter, de HTTP nem de armazenamento.

### Fluxo de dados (abrir o app)

1. `TransactionsStore.load()` chama `TransactionRepository.load()`.
2. O repositório lê o cache. Se ele tem menos de 5 minutos, devolve na hora.
3. Senão, sincroniza todas as páginas do backend (com retry), valida no mapper, grava o cache e devolve um `TransactionSnapshot`.
4. Se o servidor falhar e houver cache, devolve o cache com `isStale = true`.
5. O store emite `TransactionsLoaded`. Dashboard e extrato derivam o que exibem desse mesmo snapshot.

### Casos de uso

Não criei uma classe `UseCase` por operação. A regra de negócio mora em serviços de domínio puros (`TransactionCalculator`, `TransactionFilter`, `TransactionGrouper`, `CryptoValuation`), chamados pelos ViewModels. Um `GetTransactionsUseCase` que só repassa `repository.load()` seria uma camada sem responsabilidade.

### Injeção de dependência

`AppDependencies` (em `lib/app/dependencies.dart`) é o único lugar que instancia classes concretas. O Provider distribui as instâncias pela árvore. Testes e o teste de integração montam um `AppDependencies` com fakes.

## Alternativas descartadas

- **Pastas por camada no topo** (`lib/domain`, `lib/data`): espalha uma feature pelo projeto e dificulta dividir o trabalho num time.
- **`get_it` como service locator**: funciona, mas esconde as dependências. Com construtor + Provider, o que a classe usa aparece na assinatura.
- **Um `UseCase` por operação**: overengineering para o tamanho do app.

## Consequências

- Trocar o backend simulado por HTTP real exige só um novo `TransactionRemoteDataSource`.
- Mais arquivos que um app "tudo no widget", em troca de testes sem Flutter para todo o domínio.
