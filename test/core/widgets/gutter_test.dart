import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/core/theme/pandigo_theme.dart';
import 'package:pandigo/core/widgets/pdg_widgets.dart';

import 'helpers.dart';

/// Marge latérale des écrans : 20 (prototype), 16 sur iOS (D-40).
void main() {
  Future<double> leftOf(WidgetTester tester) async {
    await pumpPdg(
      tester,
      const PdgScaffold(children: [SizedBox(key: Key('c'), height: 10)]),
    );
    // `pumpPdg` entoure le composant d'une marge de 20.
    return tester.getTopLeft(find.byKey(const Key('c'))).dx - 20;
  }

  testWidgets('20 sur Android', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(await leftOf(tester), PdgSpace.screenGutter);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('16 sur iOS', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(await leftOf(tester), iosScreenGutter);
    expect(iosScreenGutter, 16);
    debugDefaultTargetPlatformOverride = null;
  });
}
