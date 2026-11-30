# 0005 — Offline-first: sincroniza tudo, cache local e dados desatualizados

**Status:** aceita

## Contexto

O saldo precisa ser calculado no domínio a partir de uma fonte única. Mas a API é paginada: com só a primeira página na memória, o saldo sairia errado. O app também precisa mostrar os últimos dados sem rede, avisando que podem estar desatualizados.

## Decisão

1. **Sincronização completa.** O repositório percorre todas as páginas pelo cursor, deduplica pelo id e só então monta o snapshot (tudo ou nada: uma página falhou, nada é aceito). `maxPages` protege contra cursor infinito.
2. **Cache local.** O JSON cru do backend é gravado (`SharedPreferencesTransactionCache`) com o instante da sincronização. Na leitura ele passa pelo **mesmo mapper**: cache corrompido ou adulterado é descartado, nunca exibido.
3. **Política de leitura** (`load({forceRefresh})`):
   - cache com menos de 5 minutos e sem `forceRefresh` → usa o cache, sem rede;
   - caso contrário → servidor; se der certo, grava e devolve;
   - servidor falhou e há cache → devolve o cache com `isStale = true`;
   - servidor falhou e não há cache → `Err(Failure)`.
4. **Sinalização.** Com `isStale`, a tela mostra "Dados de HH:mm, podem estar desatualizados.", com a data quando não é de hoje.
5. **Fonte única na apresentação.** `TransactionsStore` guarda o snapshot. Dashboard, extrato e detalhes derivam dele.
6. **Paginação na UI.** O extrato renderiza com `ListView.builder` e revela 20 itens por vez (scroll infinito sobre o conjunto já filtrado).

## Alternativas descartadas

- **Saldo vindo pronto do servidor**: tira a regra do domínio, contrariando o enunciado.
- **Somar só as páginas carregadas**: o saldo mudaria conforme a rolagem.
- **Banco local (drift/sqflite/hive)**: melhor para volume grande e consultas, mas 180 transações cabem com folga num JSON. É a primeira evolução se o volume crescer.

## Limitações conhecidas

- **Não escala para históricos enormes.** Com 200 mil transações, sincronizar tudo a cada abertura é inviável. A evolução é sincronizar uma **janela** (por exemplo, 12 meses) e pedir ao servidor um **saldo de abertura** no início dela, com sincronização incremental (`updated_since`) em vez de completa.
- O cache em `SharedPreferences` não é criptografado. Os dados aqui são fictícios. Com dados reais, o caminho é um banco criptografado (SQLCipher) com a chave no Keystore/Keychain (`flutter_secure_storage`).
- O backend simulado gera datas relativas ao momento em que o app abre. Por isso, entre uma abertura e outra, o "servidor" muda as datas, e o cache reflete a última versão.
