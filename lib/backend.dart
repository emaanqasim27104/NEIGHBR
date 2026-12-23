import 'dart:convert';
import 'package:http/http.dart' as http;
import 'model.dart';

class Backend {
  final String url, key;
  String? uid, _token;
  Backend(this.url, this.key) {
    if (Uri.parse(url).scheme != 'https' || key.isEmpty)
      throw ArgumentError('Check config.json');
  }
  Map<String, String> get headers => {
    'apikey': key,
    'Content-Type': 'application/json',
    if (_token != null) 'Authorization': 'Bearer $_token',
  };
  Future<dynamic> send(String path, RowData data) async {
    final r = await http
        .post(Uri.parse('$url/$path'), headers: headers, body: jsonEncode(data))
        .timeout(const Duration(seconds: 15));
    if (r.statusCode >= 300)
      throw Exception(
        'Request failed (${r.statusCode}). Check sign-in and access.',
      );
    return r.body.isEmpty ? null : jsonDecode(utf8.decode(r.bodyBytes));
  }

  Future<List<RowData>> read(String query) async {
    final r = await http
        .get(Uri.parse('$url/rest/v1/$query'), headers: headers)
        .timeout(const Duration(seconds: 15));
    if (r.statusCode >= 300)
      throw Exception('Cannot load records. Sign in again or check access.');
    return (jsonDecode(utf8.decode(r.bodyBytes)) as List)
        .cast<RowData>()
        .toList();
  }

  Future<void> signInWithPassword({
    required String email,
    required String password,
  }) async {
    final result = await send('auth/v1/token?grant_type=password', {
      'email': email,
      'password': password,
    });
    _token = result['access_token'];
    uid = result['user']['id'];
  }

  Future<void> signOut() async {
    try {
      if (_token != null) await send('auth/v1/logout?scope=local', {});
    } catch (_) {
      /* Discard local session even if offline. */
    }
    uid = null;
    _token = null;
  }
}
