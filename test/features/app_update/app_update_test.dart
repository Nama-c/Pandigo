import 'package:flutter_test/flutter_test.dart';
import 'package:pandigo/features/app_update/domain/app_update.dart';

void main() {
  AppVersion v(String raw) => AppVersion.tryParse(raw)!;

  test('lit « v1.0.3 », « 1.0.3+4 » et refuse le reste', () {
    expect(v('v1.0.3').toString(), '1.0.3');
    expect(v('1.0.3+4').toString(), '1.0.3');
    expect(v('1.1.0-beta').toString(), '1.1.0');
    expect(AppVersion.tryParse(''), isNull);
    expect(AppVersion.tryParse('latest'), isNull);
    expect(AppVersion.tryParse('1..2'), isNull);
  });

  test('compare numériquement, zéros finaux ignorés', () {
    expect(v('1.0.10') > v('1.0.9'), isTrue);
    expect(v('1.1') > v('1.0.9'), isTrue);
    expect(v('1.0') == v('1.0.0'), isTrue);
    expect(v('1.0').hashCode, v('1.0.0').hashCode);
    expect(v('1.0.2') > v('1.0.2'), isFalse);
  });

  test('une vérification par jour au plus', () {
    final now = DateTime(2026, 12, 2, 12);
    expect(isUpdateCheckDue(lastCheck: null, now: now), isTrue);
    expect(
      isUpdateCheckDue(
        lastCheck: now.subtract(const Duration(hours: 23)),
        now: now,
      ),
      isFalse,
    );
    expect(
      isUpdateCheckDue(
        lastCheck: now.subtract(const Duration(hours: 24)),
        now: now,
      ),
      isTrue,
    );
    // Horloge reculée : on vérifie.
    expect(
      isUpdateCheckDue(lastCheck: now.add(const Duration(hours: 1)), now: now),
      isTrue,
    );
  });

  test('signale une version plus récente, sauf écartée ou option coupée', () {
    final current = v('1.0.2');
    UpdateCheckState state({
      bool enabled = true,
      String? latest,
      String? dismissed,
    }) => UpdateCheckState(
      enabled: enabled,
      latest: latest == null ? null : v(latest),
      dismissed: dismissed == null ? null : v(dismissed),
    );
    expect(updateToShow(state(latest: '1.0.3'), current), v('1.0.3'));
    expect(updateToShow(state(latest: '1.0.2'), current), isNull);
    expect(updateToShow(state(latest: '1.0.1'), current), isNull);
    expect(
      updateToShow(state(enabled: false, latest: '1.0.3'), current),
      isNull,
    );
    expect(
      updateToShow(state(latest: '1.0.3', dismissed: '1.0.3'), current),
      isNull,
    );
    // Écartée la 1.0.3, la 1.0.4 est signalée.
    expect(
      updateToShow(state(latest: '1.0.4', dismissed: '1.0.3'), current),
      v('1.0.4'),
    );
    expect(updateToShow(state(latest: '1.0.3'), null), isNull);
  });
}
