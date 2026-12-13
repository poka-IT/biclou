/// The user's account: profile, alerts, terms acceptance (docs/api.md §5.5).
library;

import 'package:collection/collection.dart';

import '../../../core/json.dart';
import 'common.dart';

/// `type` of an account (docs/api.md §7.4).
enum AccountType {
  endUser('END_USER'),
  enterprise('ENTERPRISE'),
  vip('VIP'),
  unknown('');

  const AccountType(this.api);

  final String api;

  static AccountType fromApi(String? v) =>
      values.firstWhere((e) => e.api == v, orElse: () => unknown);
}

/// Marketing consent state, `optInSystem` and `optInPartner` (docs/api.md §7.4).
enum OptIn {
  unseen('UNSEEN'),
  seen('SEEN'),
  activated('ACTIVATED'),
  unknown('');

  const OptIn(this.api);

  final String api;

  static OptIn fromApi(String? v) => values.firstWhere((e) => e.api == v, orElse: () => unknown);
}

/// Street part of a postal address: `{ name, complement }`. The contract caps
/// `name` (38 characters at Lyon, feature `max.length.address`).
final class PostalAddress {
  const PostalAddress({this.name, this.complement});

  factory PostalAddress.fromJson(Json json) =>
      PostalAddress(name: json.str('name'), complement: json.str('complement'));

  final String? name;
  final String? complement;

  Json toJson() => {'name': name ?? '', 'complement': complement ?? ''};

  @override
  bool operator ==(Object other) =>
      other is PostalAddress && other.name == name && other.complement == complement;

  @override
  int get hashCode => Object.hash(name, complement);
}

/// The profile, `GET /accounts/{id}` in `vnd.account.v4` (docs/api.md §5.5).
///
/// Compared by value: the home polling re-reads it and only a change
/// should rebuild what depends on it.
final class Account {
  const Account({
    required this.id,
    this.type = AccountType.unknown,
    this.email,
    this.contractCode,
    this.firstName,
    this.lastName,
    this.sex,
    this.phoneNumber,
    this.birthDate,
    this.address,
    this.zipCode,
    this.city,
    this.country,
    this.defaultLocale,
    this.optInSystem = OptIn.unknown,
    this.optInPartner = OptIn.unknown,
    this.completion,
    this.paymentInfosId,
    this.stationBookmarks = const [],
    this.isAnonymous = false,
    this.isLocked = false,
    this.tags = const [],
    this.createdAt,
    this.updatedAt,
  });

  factory Account.fromJson(Json json) => Account(
    id: json.requiredStr('id'),
    type: AccountType.fromApi(json.str('type')),
    email: json.str('email'),
    contractCode: json.str('contractCode'),
    firstName: json.str('firstName'),
    lastName: json.str('lastName'),
    sex: json.str('sex'),
    phoneNumber: json.str('phoneNumber'),
    birthDate: json.str('birthDate'),
    address: switch (json.obj('address')) {
      final Json a => PostalAddress.fromJson(a),
      null => null,
    },
    zipCode: json.str('zipCode'),
    city: json.str('city'),
    country: json.str('country'),
    defaultLocale: json.str('defaultLocale'),
    optInSystem: OptIn.fromApi(json.str('optInSystem')),
    optInPartner: OptIn.fromApi(json.str('optInPartner')),
    completion: json.number('completion'),
    paymentInfosId: json.str('paymentInfosId'),
    stationBookmarks: bookmarkNumbers(json['stations']),
    isAnonymous: json.boolean('isAnonymous') ?? false,
    isLocked: json.boolean('isLocked') ?? false,
    tags: json.strs('tags'),
    createdAt: json.date('createdAt'),
    updatedAt: json.date('updatedAt'),
  );

  final String id;
  final AccountType type;
  final String? email;
  final String? contractCode;
  final String? firstName;
  final String? lastName;

  /// `M`, `F`, `O` (when the contract allows it) or `UNKNOWN` on a new account.
  final String? sex;
  final String? phoneNumber;

  /// `yyyy-MM-dd` as sent: a calendar date, kept as text so that no time
  /// zone can shift it.
  final String? birthDate;
  final PostalAddress? address;
  final String? zipCode;
  final String? city;
  final String? country;
  final String? defaultLocale;
  final OptIn optInSystem;
  final OptIn optInPartner;

  /// 0 to 1. The official app blocks a purchase below 1 (DC §5.3).
  final double? completion;
  final String? paymentInfosId;

  /// Favourite station numbers (`stations` of the profile).
  final List<int> stationBookmarks;
  final bool isAnonymous;

  /// A locked account cannot rent (checked by the official app before an
  /// unlock, docs/api.md §6.1).
  final bool isLocked;
  final List<String> tags;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isComplete => (completion ?? 0) >= 1.0;

  List<Object?> get _props => [
    id,
    type,
    email,
    contractCode,
    firstName,
    lastName,
    sex,
    phoneNumber,
    birthDate,
    address,
    zipCode,
    city,
    country,
    defaultLocale,
    optInSystem,
    optInPartner,
    completion,
    paymentInfosId,
    stationBookmarks,
    isAnonymous,
    isLocked,
    tags,
    createdAt,
    updatedAt,
  ];

  @override
  bool operator ==(Object other) =>
      other is Account && const DeepCollectionEquality().equals(_props, other._props);

  @override
  int get hashCode => const DeepCollectionEquality().hash(_props);
}

/// Station numbers of the profile's `stations`. Items come as numbers,
/// numeric strings or objects `{number}` / `{stationNumber}` (velov-plus
/// findings); anything else is dropped.
List<int> bookmarkNumbers(Object? stations) {
  if (stations is! List) return const [];
  final out = <int>[];
  for (final e in stations) {
    final n = switch (e) {
      final Map<Object?, Object?> m => asInt(m['number'] ?? m['stationNumber']),
      _ => asInt(e),
    };
    if (n != null && !out.contains(n)) out.add(n);
  }
  return out;
}

/// A partial profile update, `PATCH /accounts/{id}` (docs/api.md §5.5). Only the
/// fields set are sent. Completing a new account takes `sex`, `firstName`,
/// `lastName`, `birthDate` and `phoneNumber`.
final class AccountPatch {
  const AccountPatch({
    this.sex,
    this.firstName,
    this.lastName,
    this.birthDate,
    this.country,
    this.zipCode,
    this.city,
    this.phoneNumber,
    this.address,
  });

  final String? sex;
  final String? firstName;
  final String? lastName;

  /// `yyyy-MM-dd`.
  final String? birthDate;
  final String? country;
  final String? zipCode;
  final String? city;

  /// International form, `+33600000000`. The server validates it like
  /// libphonenumber and answers `400 accounts.exception.validation.failed`.
  final String? phoneNumber;
  final PostalAddress? address;

  bool get isEmpty => toJson().isEmpty;

  Json toJson() => {
    'sex': ?sex,
    'firstName': ?firstName,
    'lastName': ?lastName,
    'birthDate': ?birthDate,
    'country': ?country,
    'zipCode': ?zipCode,
    'city': ?city,
    'phoneNumber': ?phoneNumber,
    if (address != null) 'address': address!.toJson(),
  };
}

/// Known `value` of an account alert (docs/api.md §7.4).
enum AlertKind {
  noValidSubscriptions('NO_VALID_SUBSCRIPTIONS'),
  postPaymentRejected('POST_PAYMENT_REJECTED'),
  invalidCard('INVALID_CB'),
  expiringCard('EXPIRING_CB'),
  proofWaiting('PROOF_WAITING'),
  unknown('');

  const AlertKind(this.api);

  final String api;

  static AlertKind fromApi(String? v) =>
      values.firstWhere((e) => e.api == v, orElse: () => unknown);
}

/// One entry of `GET /accounts/{id}/alerts`:
/// `{ value, key, isBlockingStatus, blockingStatus }` (docs/api.md §5.5, §7.4).
final class AccountAlert {
  const AccountAlert({
    required this.kind,
    required this.value,
    this.key,
    this.isBlockingStatus = false,
  });

  factory AccountAlert.fromJson(Json json) {
    final value = json.requiredStr('value');
    return AccountAlert(
      kind: AlertKind.fromApi(value),
      value: value,
      key: json.str('key'),
      isBlockingStatus: json.boolean('isBlockingStatus') ?? json.boolean('blockingStatus') ?? false,
    );
  }

  final AlertKind kind;

  /// The raw value, kept for alerts this client does not know.
  final String value;

  /// i18n key, e.g. `no.valid.subscriptions`.
  final String? key;

  /// Whether the alert prevents renting.
  final bool isBlockingStatus;

  @override
  bool operator ==(Object other) =>
      other is AccountAlert &&
      other.value == value &&
      other.key == key &&
      other.isBlockingStatus == isBlockingStatus;

  @override
  int get hashCode => Object.hash(value, key, isBlockingStatus);
}

/// `GET /accounts/{id}/cgau`: which terms the account has accepted
/// (docs/api.md §5.5).
final class AccountCgauState {
  const AccountCgauState({this.vls = false, this.vld = false, this.parking = false});

  factory AccountCgauState.fromJson(Json json) => AccountCgauState(
    vls: json.boolean('vlsCgauValidated') ?? false,
    vld: json.boolean('vldCgauValidated') ?? false,
    parking: json.boolean('parkingCgauValidated') ?? false,
  );

  final bool vls;
  final bool vld;
  final bool parking;
}
