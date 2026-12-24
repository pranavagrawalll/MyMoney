#!/usr/bin/env bash
set -euo pipefail

cd /Users/pranav/Developer/mymoney

flutter gen-l10n
flutter analyze

flutter test --timeout 60s \
  test/lending_repository_test.dart \
  test/interactive_charts_and_navigation_test.dart \
  test/localized_screen_overflow_test.dart