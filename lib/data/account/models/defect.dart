/// Defect types offered by "je déconseille ce vélo",
/// `GET /defect-type-groups?locale=fr&withDefectTypes=true` (docs/api.md §5.2,
/// §6.4).
library;

import 'package:collection/collection.dart';

import '../../../core/json.dart';
import 'common.dart';

/// One reason of a group: `{ id, value, isCommentMandatory, rating }`.
final class DefectType {
  const DefectType({
    required this.id,
    required this.label,
    this.isCommentMandatory = false,
    this.rating,
  });

  factory DefectType.fromJson(Json json) => DefectType(
    id: json.requiredStr('id'),
    label: json.str('value') ?? json.str('label') ?? '',
    isCommentMandatory: json.boolean('isCommentMandatory') ?? false,
    rating: json.integer('rating'),
  );

  /// `bikeDefectTypeId` of process `CREATE_BIKE_DEFECT`.
  final String id;

  /// "Freine mal".
  final String label;

  /// The official app keeps "Valider" disabled until a comment is typed.
  final bool isCommentMandatory;

  /// 30 or 60: the `rating` the bike rating then sends (docs/api.md §6.4).
  final int? rating;
}

/// A group: `{ id, label: "2. Frein", translation: "Frein", isElectrical,
/// defectTypes }`.
final class DefectTypeGroup {
  const DefectTypeGroup({
    required this.id,
    required this.label,
    this.translation,
    this.isElectrical = false,
    this.types = const [],
  });

  factory DefectTypeGroup.fromJson(Json json) => DefectTypeGroup(
    id: json.requiredStr('id'),
    label: json.str('label') ?? '',
    translation: json.str('translation'),
    isElectrical: json.boolean('isElectrical') ?? false,
    types: parseList(json['defectTypes'], DefectType.fromJson, 'defect type'),
  );

  final String id;

  /// Numbered label, "2. Frein": the number gives the order.
  final String label;

  /// "Frein".
  final String? translation;

  /// Offered only for an electric bike.
  final bool isElectrical;
  final List<DefectType> types;

  static final _numbered = RegExp(r'^\s*(\d+)\s*[.)]\s*(.*)$');

  /// The number heading [label], if any.
  int? get order => int.tryParse(_numbered.firstMatch(label)?[1] ?? '');

  /// [translation], else [label] without its number.
  String get name {
    final t = translation;
    if (t != null && t.trim().isNotEmpty) return t;
    return _numbered.firstMatch(label)?[2] ?? label;
  }

  /// The groups to offer for a bike, in label order: the official app hides
  /// `isElectrical` groups for a mechanical bike (docs/api.md §6.4).
  static List<DefectTypeGroup> forBike(List<DefectTypeGroup> groups, {required bool electric}) {
    final kept = [
      for (final g in groups)
        if (electric || !g.isElectrical) g,
    ];
    // Stable: groups without a number keep the server order.
    mergeSort(kept, compare: (a, b) => (a.order ?? 1 << 20).compareTo(b.order ?? 1 << 20));
    return kept;
  }
}
