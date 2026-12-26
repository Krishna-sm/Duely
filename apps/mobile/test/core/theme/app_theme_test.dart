import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_auth_repository.dart';
import '../../support/pump_app.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('app uses an indigo theme in ${brightness.name} mode', (
      tester,
    ) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

      await tester.pumpApp(FakeAuthRepository());

      final scheme = Theme.of(tester.element(find.byType(Scaffold)))
          .colorScheme;
      final hue = HSLColor.fromColor(scheme.primary).hue;
      printOnFailure('primary: ${scheme.primary}, hue: $hue');
      expect(scheme.brightness, brightness);
      expect(hue, inInclusiveRange(220, 240));
    });
  }
}
