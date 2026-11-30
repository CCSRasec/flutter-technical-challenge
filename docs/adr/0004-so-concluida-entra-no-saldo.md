# 0004 — Só transação concluída entra no saldo

**Status:** aceita

## Contexto

As transações têm status concluída, pendente, falha e estornada. Precisa ficar decidido o que soma no saldo e nos totais, e em um lugar só.

## Decisão

`Transaction.affectsBalance` é verdadeiro **só** para `completed`. `TransactionCalculator.balance`, `summarize` e `series` usam esse mesmo critério.

- **Pendente**: o dinheiro ainda não saiu nem entrou.
- **Falha**: nunca aconteceu.
- **Estornada**: tratada como evento cancelado, e não como duas transações. O estorno não conta duas vezes.

Na interface, o que não entra no saldo aparece em cinza. Falha e estorno aparecem riscados, e os detalhes avisam: "Esta transação não entra no saldo".

## Alternativas descartadas

- **Saldo disponível = concluídas − pendentes de saída** (como alguns bancos fazem): é mais fiel ao "disponível", mas exige regra de produto que o enunciado não deu. Fica como evolução, e a mudança seria em uma linha (`affectsBalance`) mais os testes.

## Consequências

- Dashboard, extrato e detalhes sempre concordam, porque leem a mesma regra sobre o mesmo snapshot.
