import 'package:autopay_manager/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('app uses an indigo theme in ${brightness.name} mode', (
      tester,
    ) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

      await tester.pumpWidget(const MyApp());

      final scheme = Theme.of(tester.element(find.byType(Scaffold)))
          .colorScheme;
      final hue = HSLColor.fromColor(scheme.primary).hue;
      printOnFailure('primary: ${scheme.primary}, hue: $hue');
      expect(scheme.brightness, brightness);
      expect(hue, inInclusiveRange(220, 240));
    });
  }
}
