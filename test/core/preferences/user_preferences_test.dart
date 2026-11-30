import 'package:extrato_financeiro/core/preferences/user_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('sem valor salvo, o saldo aparece', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = SharedPreferencesUserPreferences(
      await SharedPreferences.getInstance(),
    );

    expect(await prefs.loadBalanceHidden(), isFalse);
  });

  test('a escolha sobrevive a uma nova instância (nova sessão)', () async {
    SharedPreferences.setMockInitialValues({});
    await SharedPreferencesUserPreferences(
      await SharedPreferences.getInstance(),
    ).saveBalanceHidden(hidden: true);

    final novaSessao = SharedPreferencesUserPreferences(
      await SharedPreferences.getInstance(),
    );

    expect(await novaSessao.loadBalanceHidden(), isTrue);
  });
}
