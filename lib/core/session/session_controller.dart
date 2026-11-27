import 'package:flutter/foundation.dart';

import '../network/api_exception.dart';
import '../network/api_service.dart';

/// Who is signed in. As on the website, the app can be browsed signed out; signing in is asked for
/// when you rate, follow, save or write.
class SessionController extends ChangeNotifier {
  SessionController(this.api);

  final ApiService api;

  Map<String, dynamic>? _user;
  bool _restoring = true;
  Map<String, dynamic> _config = const {};

  /// Bumped whenever the signed-in user or their data changes, so open screens can reload.
  int revision = 0;

  bool get isRestoring => _restoring;
  bool get isLoggedIn => _user != null;
  Map<String, dynamic>? get user => _user;
  String get username => (_user?['username'] as String?) ?? '';
  bool get hasPassword => (_user?['has_password'] as bool?) ?? true;

  /// Cloudflare Turnstile site key when the server requires the robot check on sign-up.
  String? get turnstileSiteKey => _config['turnstile_sitekey'] as String?;

  /// On launch: reuse a saved session if the server still accepts it, and read the sign-in options.
  Future<void> restore() async {
    _restoring = true;
    notifyListeners();
    final configLoad = api.config();
    try {
      _user = await api.hasSession ? await api.me() : null;
    } on ApiException {
      _user = null; // offline or the session expired: browse signed out
    }
    try {
      _config = await configLoad;
    } on ApiException {
      _config = const {};
    } finally {
      _restoring = false;
      _changed();
    }
  }

  Future<void> login(String username, String password) async {
    _user = await api.login(username, password);
    _changed();
  }

  Future<void> register(String username, String password, {String captcha = ''}) async {
    _user = await api.register(username, password, captcha: captcha);
    _changed();
  }

  void setUser(Map<String, dynamic>? user) {
    _user = user;
    _changed();
  }

  Future<void> logout() async {
    try {
      await api.logout();
    } on ApiException {
      // Already logged out locally.
    }
    setUser(null);
  }

  /// Something the signed-in user did (a rating, a follow) that other open screens should pick up.
  void touch() => _changed();

  void _changed() {
    revision++;
    notifyListeners();
  }
}
