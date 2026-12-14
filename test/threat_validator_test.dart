import 'package:flutter_test/flutter_test.dart';
import 'package:girlified/core/utilities/protection_app_store.dart';
import 'package:girlified/core/utilities/protection_keyword_store.dart';

void main() {
  const keywords = [
    'kill',
    'hurt',
    'stalk',
    'bullying',
    'harassment',
    'throw shade',
    'kys',
  ];

  const expandedKeywords = [
    'catch a case',
    'parents are watching',
    'paw',
    'sneaky link',
    'stfu',
    'gaslighting',
    'sextortion',
    'minecraft myself',
    'kill yourself',
    'kill',
    'ana',
    'corn',
    'of',
  ];

  group('ProtectionKeywordStore dynamic matcher', () {
    test('matches single words case-insensitively', () {
      expect(ProtectionKeywordStore.findMatchIn('I will kill you', keywords), 'kill');
      expect(ProtectionKeywordStore.findMatchIn('do not HURT me', keywords), 'hurt');
      expect(ProtectionKeywordStore.findMatchIn('stop bullying me', keywords), 'bullying');
    });

    test('matches multi-word phrases', () {
      expect(
        ProtectionKeywordStore.findMatchIn('they always throw shade online', keywords),
        'throw shade',
      );
    });

    test('returns null when keyword list is empty', () {
      expect(ProtectionKeywordStore.findMatchIn('kill', []), isNull);
      expect(ProtectionKeywordStore.buildMatcher([]), isNull);
    });

    test('returns null for safe text', () {
      expect(ProtectionKeywordStore.findMatchIn('Hello, have a nice day', keywords), isNull);
    });

    test('does not false-positive on pos inside other words', () {
      const posKeywords = ['pos'];
      expect(ProtectionKeywordStore.findMatchIn('positive vibes only', posKeywords), isNull);
      expect(ProtectionKeywordStore.findMatchIn('compose a reply', posKeywords), isNull);
      expect(ProtectionKeywordStore.findMatchIn('POS', posKeywords), 'pos');
    });

    test('matches expanded harassment and grooming terms', () {
      expect(ProtectionKeywordStore.findMatchIn('just stfu already', expandedKeywords), 'stfu');
      expect(
        ProtectionKeywordStore.findMatchIn('he said catch a case online', expandedKeywords),
        'catch a case',
      );
      expect(
        ProtectionKeywordStore.findMatchIn('parents are watching so be careful', expandedKeywords),
        'parents are watching',
      );
      expect(ProtectionKeywordStore.findMatchIn('code PAW means hide phone', expandedKeywords), 'paw');
      expect(
        ProtectionKeywordStore.findMatchIn('it is a sneaky link situation', expandedKeywords),
        'sneaky link',
      );
    });

    test('matches expanded abuse and self-harm evasions', () {
      expect(
        ProtectionKeywordStore.findMatchIn('stop gaslighting me', expandedKeywords),
        'gaslighting',
      );
      expect(
        ProtectionKeywordStore.findMatchIn('this is sextortion', expandedKeywords),
        'sextortion',
      );
      expect(
        ProtectionKeywordStore.findMatchIn('gonna minecraft myself tonight', expandedKeywords),
        'minecraft myself',
      );
    });

    test('prefers longer phrase over shorter word', () {
      expect(
        ProtectionKeywordStore.findMatchIn('I will kill yourself', expandedKeywords),
        'kill yourself',
      );
    });

    test('avoids common false positives for short keywords', () {
      expect(ProtectionKeywordStore.findMatchIn('banana smoothie', expandedKeywords), isNull);
      expect(ProtectionKeywordStore.findMatchIn('corn on the cob', expandedKeywords), 'corn');
      expect(ProtectionKeywordStore.findMatchIn('accountant job posting', expandedKeywords), isNull);
    });
  });

  group('mergeDefaultKeywordsIfMissing', () {
    test('returns defaults when saved list is empty', () {
      expect(
        ProtectionKeywordStore.mergeDefaultKeywordsIfMissing([]),
        ProtectionKeywordStore.defaultKeywords,
      );
    });

    test('preserves user keywords and unions missing defaults', () {
      final List<String> merged =
          ProtectionKeywordStore.mergeDefaultKeywordsIfMissing(['my custom word']);

      expect(merged.first, 'my custom word');
      expect(merged, contains('catch a case'));
      expect(merged, contains('stfu'));
      expect(merged.length, greaterThan(ProtectionKeywordStore.defaultKeywords.length));
    });

    test('does not duplicate keywords already saved', () {
      final List<String> merged = ProtectionKeywordStore.mergeDefaultKeywordsIfMissing(
        ['stfu', 'catch a case'],
      );

      expect(merged.where((k) => k == 'stfu').length, 1);
      expect(merged.where((k) => k == 'catch a case').length, 1);
    });
  });

  group('ProtectionAppStore platform identifiers', () {
    test('resolveBundleIds maps enabled app ids', () {
      expect(
        ProtectionAppStore.resolveBundleIds(['instagram', 'tiktok']),
        containsAll(['com.burbn.instagram', 'com.zhiliaoapp.musically']),
      );
    });

    test('resolvePackageNames maps enabled app ids', () {
      expect(
        ProtectionAppStore.resolvePackageNames(['instagram']),
        contains('com.instagram.android'),
      );
    });
  });
}
