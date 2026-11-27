import 'dart:async';
import 'dart:convert';
import 'dart:io' show SocketException;

import 'package:http/http.dart' as http;

import '../config/env.dart';
import 'api_exception.dart';
import 'session_store.dart';

/// Talks to the Crescendo server's JSON API (the same API the website uses).
///
/// The server tracks logins with an HttpOnly `cr_session` cookie. Native HTTP clients don't keep
/// cookies, so this class captures it from `Set-Cookie`, stores it in the Keychain / Keystore, and
/// sends it back on every request.
class ApiService {
  ApiService({http.Client? client, SessionStore? sessionStore, String? baseUrl})
      : _client = client ?? http.Client(),
        _sessionStore = sessionStore ?? SessionStore(),
        baseUrl = baseUrl ?? Env.apiBaseUrl;

  static const _cookieName = 'cr_session';
  static const _timeout = Duration(seconds: 25);
  static final _cookiePattern = RegExp('$_cookieName=([^;]*)');

  final String baseUrl;
  final http.Client _client;
  final SessionStore _sessionStore;
  String? _token;
  bool _tokenLoaded = false;

  // --- auth & account ---------------------------------------------------------

  Future<bool> get hasSession async {
    await _loadToken();
    return _token != null;
  }

  Future<Map<String, dynamic>> login(String username, String password) async =>
      (await post('/api/auth/login', {'username': username, 'password': password}))['user'] as Map<String, dynamic>;

  /// [captcha] is the Cloudflare Turnstile token, when the server asks for one.
  Future<Map<String, dynamic>> register(String username, String password, {String captcha = ''}) async =>
      (await post('/api/auth/register', {'username': username, 'password': password, 'captcha': captcha}))['user']
          as Map<String, dynamic>;

  Future<void> logout() async {
    try {
      await post('/api/auth/logout');
    } finally {
      await _setToken(null); // log out locally even if the server can't be reached
    }
  }

  /// The logged-in user, or null when there is no valid session.
  Future<Map<String, dynamic>?> me() async => (await get('/api/me'))['user'] as Map<String, dynamic>?;

  /// Which sign-in options the server has switched on ({turnstile_sitekey, google_client_id}).
  Future<Map<String, dynamic>> config() => get('/api/config');

  Future<Map<String, dynamic>> changePassword(String current, String next) async =>
      (await post('/api/me/password', {'current_password': current, 'new_password': next}))['user']
          as Map<String, dynamic>;

  Future<void> logoutEverywhere() async {
    await post('/api/me/logout-all');
    await _setToken(null);
  }

  Future<void> deleteAccount({String? password, String? confirm}) async {
    await delete('/api/me', password != null ? {'password': password} : {'confirm': confirm ?? ''});
    await _setToken(null);
  }

  // --- generic verbs ------------------------------------------------------------

  Future<Map<String, dynamic>> get(String path, {Map<String, String>? query}) => _send('GET', path, query: query);

  Future<Map<String, dynamic>> post(String path, [Object? body]) => _send('POST', path, body: body);

  Future<Map<String, dynamic>> put(String path, [Object? body]) => _send('PUT', path, body: body);

  Future<Map<String, dynamic>> delete(String path, [Object? body]) => _send('DELETE', path, body: body);

  // --- internals -----------------------------------------------------------------

  Future<Map<String, dynamic>> _send(String method, String path, {Object? body, Map<String, String>? query}) async {
    await _loadToken();
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: query);
    final request = http.Request(method, uri)..headers['Accept'] = 'application/json';
    if (_token != null) request.headers['Cookie'] = '$_cookieName=$_token';
    if (method != 'GET') {
      // The server only accepts JSON bodies on requests that change data.
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body ?? const <String, dynamic>{});
    }

    final http.Response response;
    try {
      response = await http.Response.fromStream(await _client.send(request).timeout(_timeout));
    } on TimeoutException {
      throw const ApiException(0, 'The server took too long to respond.');
    } on SocketException {
      throw ApiException(0, "Can't reach the Crescendo server at $baseUrl.");
    } on http.ClientException catch (e) {
      throw ApiException(0, "Can't reach the Crescendo server (${e.message}).");
    }

    await _captureSession(response);

    Map<String, dynamic> data = const {};
    if (response.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is Map<String, dynamic>) data = decoded;
      } on FormatException {
        // Not JSON (e.g. a proxy error page); handled by the status check below.
      }
    }

    if (response.statusCode >= 400) {
      if (response.statusCode == 401) await _setToken(null); // session expired or revoked
      throw ApiException(response.statusCode, data['error'] as String? ?? 'Request failed (${response.statusCode}).');
    }
    return data;
  }

  Future<void> _captureSession(http.Response response) async {
    final header = response.headers['set-cookie'];
    if (header == null) return;
    final match = _cookiePattern.firstMatch(header);
    if (match == null) return;
    final value = match.group(1)!;
    await _setToken(value.isEmpty ? null : value); // logout sends an empty cookie
  }

  Future<void> _loadToken() async {
    if (_tokenLoaded) return;
    _token = await _sessionStore.read();
    _tokenLoaded = true;
  }

  Future<void> _setToken(String? token) async {
    _token = token;
    _tokenLoaded = true;
    await _sessionStore.write(token);
  }
}
