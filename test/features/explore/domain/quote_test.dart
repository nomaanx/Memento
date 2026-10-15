import 'package:flutter_test/flutter_test.dart';
import 'package:memento/features/explore/domain/entities/quote.dart';

void main() {
  group('Quote JSON Parsing Tests', () {
    test('Parses valid JSON from DummyJSON API format', () {
      final json = {
        'id': 1,
        'quote': 'Life is what happens when you are busy making other plans.',
        'author': 'John Lennon',
      };

      final quote = Quote.fromJson(json);

      expect(quote.id, 1);
      expect(quote.quote, 'Life is what happens when you are busy making other plans.');
      expect(quote.author, 'John Lennon');
    });

    test('Handles missing or null fields gracefully with fallbacks', () {
      final json = <String, dynamic>{
        'id': null,
        'quote': null,
        'author': null,
      };

      final quote = Quote.fromJson(json);

      expect(quote.id, 0);
      expect(quote.quote, isNotEmpty);
      expect(quote.author, 'Unknown');
    });
  });
}
