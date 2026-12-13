import 'package:biclou/core/error/failure.dart';
import 'package:biclou/data/account/models/content.dart';
import 'package:biclou/data/account/models/support.dart';
import 'package:biclou/data/api/api_client.dart';
import 'package:biclou/state/account_help.dart';
import 'package:flutter_test/flutter_test.dart';

import '../features/account/fakes.dart';
import '../support/fakes.dart';

Faq _faq(String id, int rank) => Faq.fromJson({
  'id': id,
  'rank': rank,
  'contents': [
    {'language': 'fr', 'question': 'Q$id', 'response': 'R$id'},
  ],
});

void main() {
  test('the FAQ of a topic, by rank', () async {
    final content = FakeContentApi(
      faqsByTopic: {
        FaqTopic.payment: [_faq('b', 2), _faq('a', 1)],
      },
    );
    final c = testContainer(
      overrides: [
        ...testOverrides(),
        ...accountOverrides(content: content),
      ],
    );
    addTearDown(c.dispose);

    final faqs = await c.read(
      faqTopicProvider((contract: 'toulouse', topic: FaqTopic.payment)).future,
    );

    expect([for (final f in faqs) f.id], ['a', 'b']);
    expect(content.calls, ['faqs PAY']);
  });

  test('a support message is sent once; the busy flag drops afterwards', () async {
    final api = FakeAccountApi();
    final c = testContainer(
      overrides: [
        ...testOverrides(),
        ...accountOverrides(api: api),
      ],
    );
    addTearDown(c.dispose);
    final sub = c.listen(supportSenderProvider, (_, _) {});
    addTearDown(sub.close);

    final r = await c
        .read(supportSenderProvider.notifier)
        .send(
          const SupportMessage(
            complaintType: ComplaintType.trip,
            message: 'Le vélo est resté bloqué.',
          ),
        );

    expect(r, isA<WriteOk<void>>());
    expect(api.messages.single.complaintType, ComplaintType.trip);
    expect(c.read(supportSenderProvider), isFalse);
  });

  test('a failed message is reported, never resent', () async {
    final api = FakeAccountApi()
      ..supportResult = WriteFailed(AppFailure(FailureKind.uncertain), certain: false);
    final c = testContainer(
      overrides: [
        ...testOverrides(),
        ...accountOverrides(api: api),
      ],
    );
    addTearDown(c.dispose);

    final r = await c
        .read(supportSenderProvider.notifier)
        .send(
          const SupportMessage(
            complaintType: ComplaintType.payment,
            message: 'Montant prélevé deux fois.',
          ),
        );

    expect(r, isA<WriteFailed<void>>());
    expect(api.calls.where((x) => x == 'support').length, 1);
  });
}
