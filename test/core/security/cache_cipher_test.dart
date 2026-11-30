import 'dart:convert';

import 'package:extrato_financeiro/core/security/cache_cipher.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

void main() {
  test('abre o que selou e o texto cifrado não contém o original', () async {
    final cipher = AesGcmCacheCipher(MemoryKeyStore());

    final sealed = await cipher.seal('Mercado R\$ 12,34');

    expect(sealed, isNot(contains('Mercado')));
    expect(await cipher.open(sealed), 'Mercado R\$ 12,34');
  });

  test('mesma entrada gera textos cifrados diferentes (nonce novo)', () async {
    final cipher = AesGcmCacheCipher(MemoryKeyStore());

    expect(await cipher.seal('x'), isNot(await cipher.seal('x')));
  });

  test('gera a chave uma vez e reaproveita depois de reabrir o app', () async {
    final keys = MemoryKeyStore();
    final sealed = await AesGcmCacheCipher(keys).seal('saldo');

    expect(keys.writes, 1);
    expect(await AesGcmCacheCipher(keys).open(sealed), 'saldo');
    expect(keys.writes, 1);
  });

  test('conteúdo adulterado não abre', () async {
    final cipher = AesGcmCacheCipher(MemoryKeyStore());
    final bytes = base64Decode(await cipher.seal('saldo'));
    bytes[bytes.length ~/ 2] ^= 1;

    expect(await cipher.open(base64Encode(bytes)), isNull);
  });

  test('cifrado com outra chave não abre', () async {
    final sealed = await AesGcmCacheCipher(MemoryKeyStore()).seal('saldo');

    expect(await AesGcmCacheCipher(MemoryKeyStore()).open(sealed), isNull);
  });

  test('lixo, base64 inválido e entrada curta não abrem', () async {
    final cipher = AesGcmCacheCipher(MemoryKeyStore());

    expect(await cipher.open('não é base64'), isNull);
    expect(await cipher.open(base64Encode([1, 2, 3])), isNull);
  });

  for (final (caso, guardada) in [
    ('não é base64', 'curta'),
    ('tamanho errado', base64Encode([1, 2, 3])),
  ]) {
    test('chave guardada inválida ($caso) é trocada por uma nova', () async {
      final keys = MemoryKeyStore({AesGcmCacheCipher.keyName: guardada});
      final cipher = AesGcmCacheCipher(keys);

      expect(await cipher.open(await cipher.seal('ok')), 'ok');
      expect(
        base64Decode(keys.values[AesGcmCacheCipher.keyName]!),
        hasLength(32),
      );
    });
  }

  test('falha do Keystore não fica presa: tenta de novo depois', () async {
    final keys = MemoryKeyStore()..failNextRead = true;
    final cipher = AesGcmCacheCipher(keys);

    await expectLater(cipher.seal('x'), throwsException);
    expect(await cipher.open(await cipher.seal('x')), 'x');
  });
}
