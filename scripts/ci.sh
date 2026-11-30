#!/usr/bin/env bash
# Mesma pipeline do GitHub Actions, rodando na máquina. Sem custo.
# Uso: scripts/ci.sh [--skip-build]
set -euo pipefail
cd "$(dirname "$0")/.."

if command -v fvm >/dev/null 2>&1; then
  FLUTTER="fvm flutter"
  DART="fvm dart"
else
  FLUTTER="flutter"
  DART="dart"
fi

echo "==> Dependências"
$FLUTTER pub get

echo "==> Formatação"
$DART format --output=none --set-exit-if-changed lib test integration_test tool

echo "==> Análise estática"
$FLUTTER analyze

echo "==> Testes com cobertura"
$FLUTTER test --coverage

echo "==> Cobertura mínima (domínio + ViewModels >= 70%)"
$DART run tool/coverage_report.dart 70

if [[ "${1:-}" != "--skip-build" ]]; then
  echo "==> APK release ofuscado (flavor prod)"
  # Lê chaves de env.json se existir; sem ele o app sobe sem cotações e sem Crashlytics.
  DEFINES=()
  [[ -f env.json ]] && DEFINES=(--dart-define-from-file=env.json)
  $FLUTTER build apk --flavor prod --release --obfuscate --split-debug-info=build/symbols "${DEFINES[@]+"${DEFINES[@]}"}"
  echo "APK: build/app/outputs/flutter-apk/app-prod-release.apk"
fi
