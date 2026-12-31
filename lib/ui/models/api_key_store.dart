import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The user's own Claude API key, kept out of the ordinary settings
/// because anyone holding it can spend the user's API credits.
///
/// On Android it is saved encrypted, with the encryption key held by the
/// Android Keystore, and left out of device backups (see
/// `res/xml/backup_rules.xml`). Browsers have no equally safe place, so on
/// the web it is only kept in memory until the page closes.
class ApiKeyStore extends ChangeNotifier {
  /// An in-memory store that saves nothing (the default for tests).
  ApiKeyStore({this._key});

  static const _storageKey = 'claude_api_key';

  /// Where the key is saved; null means it is kept in memory only.
  FlutterSecureStorage? _storage;

  String? _key;

  /// Reads the saved key, and saves every later change. Tests may pass
  /// their own [storage].
  static Future<ApiKeyStore> load({
    FlutterSecureStorage storage = const FlutterSecureStorage(),
  }) async {
    if (kIsWeb) return ApiKeyStore();
    String? key;
    try {
      key = await storage.read(key: _storageKey);
    } catch (_) {
      // Unreadable: the app must still start, and the user can enter the
      // key again.
    }
    return ApiKeyStore(key: key).._storage = storage;
  }

  /// The full key, for calling Claude; null if none is set. Never show or
  /// log it: use [hint] on screen.
  String? get key => _key;

  /// Enough of the key to recognise it ("••••wxyz"); null if none is set.
  String? get hint => switch (_key) {
    final key? => '••••${key.substring(key.length - 4)}',
    null => null,
  };

  /// Why [text] can't be a Claude API key, or null if it looks like one.
  /// Only checks the shape: whether the key works is up to Claude.
  static String? problemWith(String text) {
    if (text.isEmpty) return 'Enter your API key';
    if (!RegExp(r'^sk-ant-[A-Za-z0-9_-]{16,}$').hasMatch(text)) {
      return 'Claude API keys start with "sk-ant-". Check that you copied '
          'all of it.';
    }
    return null;
  }

  /// Stores [key], replacing any earlier one. Throws, changing nothing, if
  /// the device can't save it.
  Future<void> save(String key) async {
    assert(problemWith(key) == null);
    await _storage?.write(key: _storageKey, value: key);
    _key = key;
    notifyListeners();
  }

  /// Erases the key. Throws, changing nothing, if the device can't.
  Future<void> remove() async {
    await _storage?.delete(key: _storageKey);
    _key = null;
    notifyListeners();
  }
}
