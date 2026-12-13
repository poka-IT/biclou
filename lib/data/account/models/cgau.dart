/// Terms of use (CGAU), `GET /cgau`, `/cgau/{type}/valid` (docs/api.md §5.2).
library;

import '../../../core/json.dart';
import 'common.dart';

/// CGAU family (docs/api.md §5.2).
enum CgauType {
  /// Bike sharing.
  vls('VLS'),

  /// Long-term rental.
  vld('VLD'),
  parking('PARKING'),
  unknown('');

  const CgauType(this.api);

  final String api;

  static CgauType fromApi(String? v) => values.firstWhere((e) => e.api == v, orElse: () => unknown);
}

enum AmendmentLevel {
  major('MAJOR'),
  minor('MINOR'),
  unknown('');

  const AmendmentLevel(this.api);

  final String api;

  static AmendmentLevel fromApi(String? v) =>
      values.firstWhere((e) => e.api == v, orElse: () => unknown);
}

/// A terms version: `{ version, type, amendmentLevel, validityStart,
/// isValid, documentId }`. The valid [version] goes into subscription
/// processes as `cgauVersion` (docs/api.md §5.2, §6.5).
final class Cgau {
  const Cgau({
    required this.version,
    this.type = CgauType.unknown,
    this.amendmentLevel = AmendmentLevel.unknown,
    this.validityStart,
    this.isValid = false,
    this.documentId,
  });

  factory Cgau.fromJson(Json json) => Cgau(
    version: json.requiredStr('version'),
    type: CgauType.fromApi(json.str('type')),
    amendmentLevel: AmendmentLevel.fromApi(json.str('amendmentLevel')),
    validityStart: json.day('validityStart'),
    isValid: json.boolean('isValid') ?? false,
    documentId: json.str('documentId'),
  );

  /// `003.002` at Lyon, `6.1` at Toulouse: an opaque string.
  final String version;
  final CgauType type;
  final AmendmentLevel amendmentLevel;
  final DateTime? validityStart;
  final bool isValid;
  final String? documentId;
}
