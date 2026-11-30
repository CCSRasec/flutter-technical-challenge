# 0002 — Dinheiro em centavos e arredondamento meio-para-par

**Status:** aceita

## Contexto

`double` não representa 0,1 exatamente: `0.1 + 0.2 != 0.3`. O erro se acumula em somas e aparece no saldo. O enunciado proíbe `double` para valores monetários.

## Decisão

- `Money` guarda **centavos em `int`**. Soma, subtração e comparação são exatas.
- O backend simulado já trafega centavos (`"amount": 1234`).
- A CoinGecko devolve `double`. A conversão acontece **uma vez, no mapper** (`CoinGeckoMapper`), via `DecimalToCents`:
  - parte da representação decimal do número (`toString`), e não de `valor * 100`, porque `1.005 * 100` dá `100.49999999999999`;
  - arredonda **meio-para-par** (arredondamento bancário): 0,125 → 0,12 e 0,135 → 0,14. Exatamente na metade, vai para o centavo par, e o arredondamento não puxa os totais sempre para cima;
  - valor não finito, negativo ou fora do limite de `int` vira `FormatException`, e o repositório converte em `InvalidDataFailure`.
- A quantidade de cripto também é inteira: unidades de 10⁻⁸ (como o satoshi). Preço × quantidade é calculado em `BigInt` com o mesmo meio-para-par (`CryptoValuation`).
- A formatação (`AppFormatters.money`) também só usa inteiros: reais = `cents ~/ 100`, centavos = `cents % 100`.

## Alternativas descartadas

- **Pacote `decimal`**: resolve, mas é uma dependência a mais para algo que `int` resolve com 2 casas fixas.
- **Arredondamento meio-para-cima**: é o "da escola", mas enviesa somas de muitos valores para cima.

## Consequências

- Valores até ±92 quatrilhões de reais cabem em `int` de 64 bits. Na web, `int` vira `double` acima de 2⁵³ (fora do escopo, o app é mobile).
- Moedas com mais de 2 casas exigiriam um `Money` com escala.
