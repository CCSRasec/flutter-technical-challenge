# 0010 — Canal nativo Kotlin/Swift para checar o bloqueio de tela

**Status:** aceita (diferencial)

## Contexto

A vaga pede integração com código nativo (Kotlin e Swift). Para um app financeiro, um aparelho sem bloqueio de tela é um risco: quem pegar o celular desbloqueado vê o saldo.

## Decisão

- `MethodChannel('br.com.desafio.extrato/device_security')`, método `isDeviceSecure`:
  - **Android** (`MainActivity.kt`): `KeyguardManager.isDeviceSecure` (PIN, padrão, senha ou biometria);
  - **iOS** (`AppDelegate.swift`): `LAContext().canEvaluatePolicy(.deviceOwnerAuthentication)` (código, Face ID ou Touch ID).
- No Dart, a abstração `DeviceSecurity` com a implementação `MethodChannelDeviceSecurity`. Erro nativo ou plataforma sem implementação viram `null`, e o app não quebra nem avisa.
- O dashboard mostra um aviso quando a resposta é explicitamente `false`.

## Alternativas descartadas

- **Pigeon**: gera código tipado dos dois lados e evita erro de string no nome do canal/método. É o caminho para um canal com vários métodos. Para um único `bool`, o `MethodChannel` manual é mais fácil de explicar.
- **Usar `local_auth` também para esta checagem**: o plugin responde se há biometria, mas não se há bloqueio de tela. O `local_auth` entrou depois, para outra coisa: pedir biometria ao revelar o saldo ([ADR 0012](0012-cache-cifrado-e-biometria.md)).

## Consequências

- O lado Dart é testado com um mock do canal. O código nativo não tem teste unitário próprio: os dois lados compilam e rodam no teste de integração (emulador Android API 37 e simulador iPhone 17, iOS 27).
