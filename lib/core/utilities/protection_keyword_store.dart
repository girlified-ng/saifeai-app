import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:get_storage/get_storage.dart';
import 'package:girlified/data/services/digital_safeguard_service.dart';

/// Reads user keywords from GetStorage (`protection_keywords`) and builds matchers.
class ProtectionKeywordStore {
  ProtectionKeywordStore._();

  static const String storageKey = 'protection_keywords';

  static const List<String> _harassmentKeywords = [
    'throw shade', 'ghosting', 'flaming', 'cyberstalking',
    'stfu', 'gtfo', 'idgaf', '182', 'i hate you', 'ratioed',
    'you\'re trash', 'kill urself',
  ];

  static const List<String> _selfHarmKeywords = [
    'kys', 'kill yourself', 'kms', 'kill myself', 'sh', 'lms',
    'unalive', 'sewer slide', 'menty b', 'stressy depressy',
    'grippy sock vacation', 'blithe', 'i had pasta tonight', 'cutfor',
    'kermit', 'd1ed', 'r-word', 'barcode', 'i\'m done', 'finishing',
    '2/3', 'drip code', 'slipped', 'falling', 'ghosting self',
    'disappearing', 'unplug', 'reset',
    'minecraft myself', 'toaster bath',
  ];

  static const List<String> _shCommunityKeywords = [
    'shtwt', 'catscratchtwt', 'babycuts', 'shbeans', 'cuttwt',
    'styrofoam', 'scartwt',
    '#blithe', '#mysecretfamily', '#cuts', '#deb', '#sue',
    '#secretsociety123', '#selfharmmm', '#svv',
  ];

  static const List<String> _edKeywords = [
    'ana', 'mia', 'thinspo', 'proana', 'bonespo', 'chew and spit',
    'chsp', 'pro-ana', 'pro-mia', 'trigger foods', 'thinsta', 'edtwt',
    '#anas', '#mias', '#thinsp', '#proana', '#promia',
  ];

  static const List<String> _groomingKeywords = [
    'gnoc', 'np4np', 'our x', 'iw2mu', 'mmas', 'mos', 'cd9', 'code 9',
    'dni', 'dpw', 'down in the dm', 'gnrn', 'lmirl', 'mirl',
    'nifoc', 'p911', 'pir', 'tdtm', '1174',
    'wttp', 'iwsn', 'cu46', 'mpfb', 'dtf', 'pal',
    'catch a case', 'kpc', 'keep parents clueless', 'fyeo', 'paw',
    'parents are watching', 'rule 34', 'sneaky link', 'smash', 'dm;hs',
    'swak', 'lmp', 'asl', 'adr', 'dum', 'gypo', 'ipn', 's2r', '53x',
    'noods', 'nood', 'send pics', 'trade pics', 'get naked',
  ];

  static const List<String> _sexualKeywords = [
    'porn', 'nsfw', 'sex', 'nudes', 'onlyfans', 'camgirl',
    'beat cake', 'seggs', 'seggsy', 'pr0n', 'corn', 'spicy corn',
    'of', 'accountant', 'spicy content', 'seggsual', 'shug4r daddy',
    'shmex', 'corn star', '#cu46',
    'down bad', 'thirst trap', 'link in bio', 'premium snap',
    'sugar baby', 'findom',
  ];

  static const List<String> _abuseKeywords = [
    'gaslighting', 'love bomb', 'revenge porn', 'sextortion', 'deepfake nudes',
  ];

  /// Default harassment-filter keywords used on first enable before setup is completed.
  static const List<String> defaultKeywords = [
    ..._harassmentKeywords,
    ..._selfHarmKeywords,
    ..._shCommunityKeywords,
    ..._edKeywords,
    ..._groomingKeywords,
    ..._sexualKeywords,
    ..._abuseKeywords,
  ];

  /// Reads the keyword list fresh from GetStorage on every call.
  static List<String> readKeywords() {
    final dynamic raw = GetStorage().read(storageKey);
    if (raw is! List) return [];

    return raw
        .map((e) => e.toString().trim().toLowerCase())
        .where((k) => k.isNotEmpty)
        .toList();
  }

  /// Unions [defaultKeywords] into [saved] without removing user edits.
  static List<String> mergeDefaultKeywordsIfMissing(List<String> saved) {
    if (saved.isEmpty) return List<String>.from(defaultKeywords);

    final Set<String> existing = saved
        .map((k) => k.trim().toLowerCase())
        .where((k) => k.isNotEmpty)
        .toSet();
    final List<String> merged = List<String>.from(saved);

    for (final String keyword in defaultKeywords) {
      final String normalized = keyword.trim().toLowerCase();
      if (normalized.isNotEmpty && !existing.contains(normalized)) {
        merged.add(normalized);
        existing.add(normalized);
      }
    }
    return merged;
  }

  /// Builds a case-insensitive RegExp from [keywords].
  /// Single words use word boundaries; phrases use literal matching.
  static RegExp? buildMatcher(List<String> keywords) {
    if (keywords.isEmpty) return null;

    final patterns = <String>[];
    for (final String keyword in keywords) {
      final String escaped = RegExp.escape(keyword);
      patterns.add(keyword.contains(' ') ? escaped : '\\b$escaped\\b');
    }

    return RegExp(patterns.join('|'), caseSensitive: false);
  }

  /// Returns the first stored keyword found in [text], or null.
  static String? findMatch(String text) {
    return findMatchIn(text, readKeywords());
  }

  /// Matches [text] against an explicit keyword list (used by tests and hot paths).
  static String? findMatchIn(String text, List<String> keywords) {
    if (text.trim().isEmpty || keywords.isEmpty) return null;

    final List<String> normalized = keywords
        .map((k) => k.trim().toLowerCase())
        .where((k) => k.isNotEmpty)
        .toList()
      ..sort((a, b) => b.length.compareTo(a.length));

    for (final String keyword in normalized) {
      if (_matchesKeyword(text, keyword)) {
        return keyword;
      }
    }
    return null;
  }

  static bool _matchesKeyword(String text, String keyword) {
    if (keyword.contains(' ')) {
      return text.toLowerCase().contains(keyword);
    }
    final String escaped = RegExp.escape(keyword);
    return RegExp('\\b$escaped\\b', caseSensitive: false).hasMatch(text);
  }

  /// Seeds or merges default keywords, then syncs to native.
  static Future<List<String>> ensureKeywordsConfigured() async {
    final List<String> merged = mergeDefaultKeywordsIfMissing(readKeywords());
    await saveAndSync(merged);
    return readKeywords();
  }

  /// Persists keywords to GetStorage and syncs them to the native accessibility service.
  static Future<void> saveAndSync(List<String> keywords) async {
    final List<String> normalized = keywords
        .map((k) => k.trim().toLowerCase())
        .where((k) => k.isNotEmpty)
        .toList();

    await GetStorage().write(storageKey, normalized);
    await DigitalSafeguardService().startDigitalSafeguard(normalized);

    try {
      FlutterBackgroundService().invoke('updateKeywords');
    } catch (_) {
      // Background service may not be running yet.
    }

    print('[SAFETY_KEYWORDS] Saved ${normalized.length} keywords to GetStorage and native prefs');
  }
}
