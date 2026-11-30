# 0003 — Datas em UTC, calendário e relógio injetados

**Status:** aceita

## Contexto

"Armazenar e trafegar datas em UTC, exibindo-as no fuso local" e "virada de dia por fuso horário" são requisitos. Uma transação às 23:30 em São Paulo já é dia seguinte em UTC.

## Decisão

- Toda data do domínio é um instante UTC. O mapper rejeita data sem fuso explícito.
- Períodos são intervalos meio-abertos `[início, fim)` em UTC (`DateRange`): cada instante cai em exatamente um período.
- O "dia" é uma interpretação local, feita por `LocalCalendar`:
  - `DeviceCalendar` no app (fuso do aparelho);
  - `FixedOffsetCalendar` nos testes (UTC−3 fixo), para que eles passem em qualquer máquina.
- `LocalCalendar.wallClockOf` dá a hora de parede para exibir. A formatação nunca chama `toLocal()` direto.
- O relógio (`DateTime Function() now`) é injetado em repositórios e ViewModels. Nenhuma regra chama `DateTime.now()`.
- O período escolhido pelo usuário (`PeriodChoice`: tudo, últimos N dias, personalizado) fica em dias do calendário e só vira `DateRange` na hora de filtrar.

## Alternativas descartadas

- **Guardar data local**: ambígua na troca de fuso e no horário de verão.
- **Pacote `clock`**: resolveria o relógio, mas um `typedef` de função basta.

## Consequências

- A suíte passa com `TZ=UTC`, `TZ=Asia/Tokyo` e no fuso da máquina (UTC−4).
- `FixedOffsetCalendar` não modela horário de verão. O Brasil não tem horário de verão hoje. Para outros países, o app usa o `DeviceCalendar`, que segue o sistema.
