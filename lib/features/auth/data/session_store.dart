import 'package:shared_preferences/shared_preferences.dart';

/// Remembers which account is signed in between app launches.
class SessionStore {
  const SessionStore(this._prefs);

  final SharedPreferences _prefs;

  static const _userIdKey = 'session_user_id';

  // Keys written by older app versions, which stored the email instead of
  // the user id. Read once so existing users stay signed in after updating.
  static const _legacyEmailKey = 'session_email';
  static const _legacyUsernameKey = 'session_username';

  int? get userId => _prefs.getInt(_userIdKey);

  String? get legacyEmail => _prefs.getString(_legacyEmailKey);

  Future<void> save(int userId) async {
    await _prefs.setInt(_userIdKey, userId);
    await _clearLegacy();
  }

  Future<void> clear() async {
    await _prefs.remove(_userIdKey);
    await _clearLegacy();
  }

  Future<void> _clearLegacy() async {
    await _prefs.remove(_legacyEmailKey);
    await _prefs.remove(_legacyUsernameKey);
  }
}
