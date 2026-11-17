import 'package:meta/meta.dart';

/// Erreur attendue (validation, doublon, fichier invalide, permission
/// refusée), renvoyée dans un [Result] (ADR-0015).
///
/// Chaque fonctionnalité déclare sa hiérarchie scellée, par exemple
/// `sealed class CategoryFailure extends Failure`, pour que le compilateur
/// impose de traiter chaque cas. La présentation traduit chaque cas en message
/// de la spécification ; un `Failure` ne porte jamais de texte affiché.
abstract base class Failure {
  const Failure();

  /// Identifiant technique stable, utilisable dans le journal de diagnostic :
  /// `category.duplicate_name`. Il ne contient aucune donnée de l'utilisateur.
  String get code;

  @override
  String toString() => 'Failure($code)';
}

/// Résultat d'une opération qui peut échouer de façon attendue.
///
/// Les anomalies (bogue, base corrompue) restent des exceptions, capturées
/// globalement et journalisées.
@immutable
sealed class Result<T, F extends Failure> {
  const Result();

  bool get isOk => this is Ok<T, F>;
  bool get isErr => this is Err<T, F>;

  /// La valeur en cas de succès, sinon `null`.
  T? get valueOrNull => switch (this) {
    Ok(:final value) => value,
    Err() => null,
  };

  /// L'erreur en cas d'échec, sinon `null`.
  F? get failureOrNull => switch (this) {
    Ok() => null,
    Err(:final failure) => failure,
  };

  /// Applique [ok] ou [err] selon le cas.
  R fold<R>(R Function(T value) ok, R Function(F failure) err) =>
      switch (this) {
        Ok(:final value) => ok(value),
        Err(:final failure) => err(failure),
      };

  /// Transforme la valeur d'un succès ; un échec passe tel quel.
  Result<U, F> map<U>(U Function(T value) transform) => switch (this) {
    Ok(:final value) => Ok(transform(value)),
    Err(:final failure) => Err(failure),
  };

  /// Enchaîne une opération qui peut elle-même échouer.
  Result<U, F> then<U>(Result<U, F> Function(T value) next) => switch (this) {
    Ok(:final value) => next(value),
    Err(:final failure) => Err(failure),
  };
}

/// Succès portant [value].
final class Ok<T, F extends Failure> extends Result<T, F> {
  const Ok(this.value);

  final T value;

  @override
  bool operator ==(Object other) => other is Ok<T, F> && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'Ok($value)';
}

/// Échec attendu portant [failure].
final class Err<T, F extends Failure> extends Result<T, F> {
  const Err(this.failure);

  final F failure;

  @override
  bool operator ==(Object other) =>
      other is Err<T, F> && other.failure == failure;

  @override
  int get hashCode => failure.hashCode;

  @override
  String toString() => 'Err($failure)';
}
