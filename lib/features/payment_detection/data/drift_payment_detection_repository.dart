import 'package:clock/clock.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/columns.dart';
import '../../../core/database/pandigo_database.dart';
import '../../../core/money/money.dart';
import '../domain/payment_detection_repository.dart';
import '../domain/payment_suggestion.dart';

/// Suggestions dans `payment_suggestions`, réglage dans `settings` (réglage
/// de l'appareil, hors sauvegarde : DATA_MODEL.md §8).
final class DriftPaymentDetectionRepository
    implements PaymentDetectionRepository {
  DriftPaymentDetectionRepository(this._db, {required this._clock});

  final PandigoDatabase _db;
  final Clock _clock;

  static const enabledKey = 'payment_detection_enabled';

  /// Identifiant dérivé de la notification (UUID v5) : la même notification
  /// donne toujours la même ligne, donc une seule suggestion (D-59).
  static String idFor(String notificationKey) => const Uuid().v5(
    Namespace.url.value,
    'https://pandigo.app/notification/$notificationKey',
  );

  @override
  Stream<List<PaymentSuggestion>> watchPending() =>
      (_db.select(_db.paymentSuggestions)
            ..where((s) => s.status.equals(SuggestionStatus.pending.name))
            ..orderBy([(s) => OrderingTerm.desc(s.detectedAt)]))
          .watch()
          .map((rows) => [for (final row in rows) _toDomain(row)]);

  @override
  Future<int> addDetected(List<DetectedPayment> payments) async {
    var added = 0;
    await _db.transaction(() async {
      for (final p in payments) {
        final id = idFor(p.key);
        final seen = await (_db.select(
          _db.paymentSuggestions,
        )..where((s) => s.id.equals(id))).getSingleOrNull();
        // Déjà vue, même ignorée ou acceptée : pas de seconde suggestion.
        if (seen != null) continue;
        await _db
            .into(_db.paymentSuggestions)
            .insert(
              PaymentSuggestionsCompanion.insert(
                id: id,
                amountMinor: p.amount.minor,
                currencyCode: p.amount.currency.code,
                sourcePackage: p.sourcePackage,
                detectedAt: toMillis(p.detectedAt),
                status: SuggestionStatus.pending.name,
              ),
            );
        added++;
      }
    });
    return added;
  }

  @override
  Future<void> ignore(String id) => _setStatus(id, SuggestionStatus.ignored);

  @override
  Future<void> accept(String id, String transactionId) =>
      _setStatus(id, SuggestionStatus.accepted, transactionId: transactionId);

  Future<void> _setStatus(
    String id,
    SuggestionStatus status, {
    String? transactionId,
  }) =>
      (_db.update(_db.paymentSuggestions)..where((s) => s.id.equals(id))).write(
        PaymentSuggestionsCompanion(
          status: Value(status.name),
          transactionId: transactionId == null
              ? const Value.absent()
              : Value(transactionId),
        ),
      );

  @override
  Stream<bool> watchEnabled() =>
      (_db.select(_db.settings)..where((s) => s.key.equals(enabledKey)))
          .watchSingleOrNull()
          .map((row) => row?.value == 'true')
          .distinct();

  @override
  Future<void> setEnabled({required bool enabled}) => _db
      .into(_db.settings)
      .insertOnConflictUpdate(
        SettingsCompanion.insert(
          key: enabledKey,
          value: '$enabled',
          updatedAt: nowMillis(_clock),
        ),
      );

  PaymentSuggestion _toDomain(PaymentSuggestionRow row) => PaymentSuggestion(
    id: row.id,
    amount: Money(
      row.amountMinor,
      Currency.tryParse(row.currencyCode) ?? Currency.defaultCurrency,
    ),
    sourcePackage: row.sourcePackage,
    detectedAt: fromMillis(row.detectedAt)!.toLocal(),
    status: SuggestionStatus.fromStorage(row.status),
    transactionId: row.transactionId,
  );
}
