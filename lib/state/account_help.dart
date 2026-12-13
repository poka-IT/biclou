import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/error/failure.dart';
import '../core/log/log.dart';
import '../data/account/models/cgau.dart';
import '../data/account/models/content.dart';
import '../data/account/models/support.dart';
import '../data/api/api_client.dart';
import 'account.dart';
import 'services.dart';

part 'account_help.g.dart';

/// The FAQ entries of one topic of a contract (`POST /faqs/search`), by
/// rank.
@riverpod
Future<List<Faq>> faqTopic(Ref ref, ({String contract, FaqTopic topic}) key) async {
  final faqs = await ref.watch(contractContentApiProvider(key.contract)).faqs(key.topic);
  return [...faqs]..sort((a, b) => (a.rank ?? 1 << 30).compareTo(b.rank ?? 1 << 30));
}

/// The terms of use in force for bike sharing (`GET /cgau/VLS/valid`).
@riverpod
Future<Cgau> validTerms(Ref ref, String contract) =>
    ref.watch(contractContentApiProvider(contract)).validCgau();

/// Sends messages to customer service. The state is true while sending.
@riverpod
class SupportSender extends _$SupportSender {
  @override
  bool build() => false;

  /// `POST /accounts/{id}/mail`, sent once: a lost answer is reported as
  /// uncertain and never resent (no endpoint lists sent messages).
  Future<WriteResult<void>> send(SupportMessage message) async {
    final api = ref.read(accountApiProvider);
    if (api == null) {
      return WriteFailed(
        AppFailure(FailureKind.sessionExpired, operation: 'support.mail'),
        certain: true,
      );
    }
    state = true;
    try {
      final result = await api.sendSupportMessage(message);
      log.i('account', 'support message', {
        'type': message.complaintType.api,
        'chars': message.message.length,
        'ok': result is WriteOk,
      });
      return result;
    } finally {
      if (ref.mounted) state = false;
    }
  }
}
