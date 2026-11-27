import 'package:riverpod/riverpod.dart';

/// Écrans du système ouverts par Pandigo (feuille de partage, sélecteur de
/// fichiers, code du téléphone) : y aller met Pandigo en arrière-plan, mais
/// ne doit pas le verrouiller au retour (§3.17).
final class SystemScreenGuard {
  int _open = 0;

  /// Un écran du système est ouvert.
  bool get active => _open > 0;

  Future<T> run<T>(Future<T> Function() body) async {
    _open++;
    try {
      return await body();
    } finally {
      _open--;
    }
  }
}

final systemScreenGuardProvider = Provider<SystemScreenGuard>(
  (ref) => SystemScreenGuard(),
);
