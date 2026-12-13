import 'package:biclou/data/account/models/content.dart';
import 'package:biclou/domain/account_help.dart';
import 'package:flutter_test/flutter_test.dart';

Faq _faq(String id, String question, String response, {int? rank}) => Faq.fromJson({
  'id': id,
  'rank': ?rank,
  'contents': [
    {'language': 'en', 'question': 'Payment question', 'response': 'Answer'},
    {'language': 'fr', 'question': question, 'response': response},
  ],
});

void main() {
  group('searchFaqs', () {
    final faqs = [
      _faq('1', 'Comment mettre à jour ma carte bancaire ?', 'Depuis Mon compte.'),
      _faq(
        '2',
        'Pourquoi une pré-autorisation de 150 € ?',
        'La caution est bloquée sur votre carte.',
      ),
      _faq(
        '3',
        'Comment marchent les points ?',
        'Rendre un vélo dans une station vide rapporte 10 points.',
      ),
    ];

    test('an empty query returns everything, in order', () {
      expect([for (final f in searchFaqs(faqs, '  ')) f.id], ['1', '2', '3']);
    });

    test('matches without case nor accents, questions before answers', () {
      expect([for (final f in searchFaqs(faqs, 'CARTE')) f.id], ['1', '2']);
      expect([for (final f in searchFaqs(faqs, 'pre-autorisation')) f.id], ['2']);
      expect([for (final f in searchFaqs(faqs, 'pré autorisation')) f.id], ['2']);
    });

    test('every word must appear', () {
      expect([for (final f in searchFaqs(faqs, 'station vide')) f.id], ['3']);
      expect(searchFaqs(faqs, 'station pleine'), isEmpty);
    });

    test('reads the French entry, and a Faq seen twice comes once', () {
      expect(searchFaqs(faqs, 'payment'), isEmpty);
      expect(searchFaqs([faqs.first, faqs.first], 'carte').length, 1);
    });
  });

  group('foldText', () {
    test('lower case, no accents, punctuation as spaces', () {
      expect(foldText("Où l'Été, Ça !"), 'ou l ete ca');
      expect(foldText('Œuvre'), 'oeuvre');
    });
  });

  group('checkSupportMessage', () {
    test('a message of 10 characters or more passes', () {
      expect(checkSupportMessage('Mon vélo est resté bloqué.'), isNull);
    });

    test('empty or too short', () {
      expect(checkSupportMessage('   '), SupportMessageIssue.empty);
      expect(checkSupportMessage('Bonjour'), SupportMessageIssue.tooShort);
    });

    test('too long', () {
      expect(checkSupportMessage('a' * (supportMessageMax + 1)), SupportMessageIssue.tooLong);
    });
  });
}
