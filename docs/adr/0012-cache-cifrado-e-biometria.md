# 0012 — Cache cifrado e biometria para revelar o saldo

**Status:** aceita

## Contexto

O cache guarda o extrato inteiro: descrições, valores e datas. É dado financeiro, e o enunciado pede armazenamento seguro para dado sensível. Em texto puro no `SharedPreferences`, ele fica legível para quem tiver acesso ao sistema de arquivos (aparelho com root, backup, perícia). O saldo na tela também fica exposto a quem pegar o celular desbloqueado.

## Decisão

### Cache

- O JSON continua no `SharedPreferences`, mas **cifrado com AES-256-GCM** (pacote `cryptography`). O GCM cifra e autentica: conteúdo alterado ou cifrado com outra chave não abre.
- A **chave** tem 256 bits, é gerada no primeiro uso e fica no **Keystore** (Android) ou no **Keychain** (iOS) via `flutter_secure_storage`. Ela nunca vai para o `SharedPreferences` nem para log.
- Nonce aleatório a cada gravação: o mesmo extrato gera textos cifrados diferentes.
- O cache que não abre (adulterado, chave perdida, versão antiga) é **descartado**, e o app sincroniza de novo. O cache em texto puro da versão anterior (`transactions_cache_v1`) é apagado no primeiro acesso.
- Falha do Keystore vira "sem cache". A tentativa seguinte começa do zero e não reaproveita a falha.

### Biometria

- **Ocultar** o saldo é livre. **Revelar** pede biometria, com fallback para PIN, padrão ou senha do aparelho (`local_auth`, `biometricOnly: false`).
- Autenticação negada ou cancelada mantém o saldo oculto e mostra "Saldo mantido oculto.".
- Aparelho **sem nenhum bloqueio** configurado: não há o que pedir, então o saldo é revelado. O dashboard já avisa que falta bloqueio de tela ([ADR 0010](0010-integracao-nativa.md)). Bloquear para sempre deixaria o usuário sem acesso ao próprio saldo.
- No Android, a `MainActivity` passou a estender `FlutterFragmentActivity` (exigência do `local_auth`) e o manifesto declara `USE_BIOMETRIC`. No iOS, o `Info.plist` tem `NSFaceIDUsageDescription`.

## Alternativas descartadas

- **Guardar o cache inteiro no `flutter_secure_storage`**: o Keychain e o Keystore servem para segredos pequenos, não para centenas de KB de extrato.
- **SQLCipher** (`sqflite_sqlcipher`): faz sentido quando o cache vira banco com consultas. Aqui o cache é um blob lido inteiro na abertura; trocar a persistência inteira só para cifrar seria complexidade sem ganho.
- **`biometricOnly: true`**: excluiria quem não cadastrou digital ou rosto, mesmo tendo PIN.
- **Pedir biometria ao abrir o app**: mais atrito a cada uso. O dado exposto na primeira tela é o saldo, e ele já começa oculto se o usuário preferir.

## Consequências

- A cifra é testada com uma `KeyStore` em memória: ida e volta, nonce novo, adulteração, chave errada, chave inválida e falha do Keystore. O cache testa que o disco não contém descrição nem valor.
- `AesGcm` em Dart puro custa alguns milissegundos para um extrato de centenas de itens, o que não aparece na abertura. Se o volume crescer, `cryptography_flutter` usa a implementação nativa sem mudar a interface.
- Desinstalar o app no Android apaga a chave e o cache juntos. No iOS, o Keychain pode sobreviver à desinstalação; o cache não sobrevive, então a chave órfã não expõe nada.
