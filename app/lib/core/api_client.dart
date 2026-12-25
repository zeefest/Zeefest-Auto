import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:supabase/supabase.dart';

class ApiClient {
  static const FlutterSecureStorage storage = FlutterSecureStorage();
  static SupabaseClient? _db;
  static String apiUrl = '';
  static String sbUrl = '';
  static String sbAnon = '';

  static SupabaseClient get db {
    final c = _db;
    if (c == null) throw Exception('Not connected to Supabase yet.');
    return c;
  }

  static bool get isReady => _db != null && _db!.auth.currentSession != null;
  static String get userId => db.auth.currentUser!.id;

  static void init({
    required String backendUrl,
    required String supabaseUrl,
    required String supabaseAnon,
  }) {
    apiUrl = backendUrl.trim().replaceAll(RegExp(r'/+$'), '');
    sbUrl = supabaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    sbAnon = supabaseAnon.trim();

    _db = SupabaseClient(
      sbUrl,
      sbAnon,
      authOptions: const AuthClientOptions(authFlowType: AuthFlowType.implicit),
    );
    _db!.auth.onAuthStateChange.listen((state) {
      final rt = state.session?.refreshToken;
      if (rt != null) storage.write(key: 'refresh', value: rt);
    });
  }

  static Future<void> saveConnectionMeta({
    required String backendUrl,
    required String supabaseUrl,
    required String supabaseAnon,
    required String email,
  }) async {
    await storage.write(key: 'api', value: backendUrl.trim());
    await storage.write(key: 'url', value: supabaseUrl.trim());
    await storage.write(key: 'anon', value: supabaseAnon.trim());
    await storage.write(key: 'email', value: email.trim());
  }

  static Future<void> signOut() async {
    if (_db != null) {
      await _db!.auth.signOut();
    }
    await storage.delete(key: 'refresh');
  }

  static Future<Map<String, dynamic>> post(String path, [Map<String, dynamic>? body]) async {
    final token = db.auth.currentSession?.accessToken ?? '';
    final uri = Uri.parse('$apiUrl/api/$path');
    final resp = await http
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'x-sb-url': sbUrl,
            'x-sb-key': sbAnon,
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode(body ?? {}),
        )
        .timeout(const Duration(seconds: 60));
    if (resp.statusCode >= 400) {
      throw Exception(_friendlyError(resp.body, resp.statusCode));
    }
    return jsonDecode(resp.body) as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> get(String path) async {
    final token = db.auth.currentSession?.accessToken ?? '';
    final uri = Uri.parse('$apiUrl/api/$path');
    final resp = await http
        .get(
          uri,
          headers: {
            'x-sb-url': sbUrl,
            'x-sb-key': sbAnon,
            'Authorization': 'Bearer $token',
          },
        )
        .timeout(const Duration(seconds: 35));
    if (resp.statusCode >= 400) {
      throw Exception(_friendlyError(resp.body, resp.statusCode));
    }
    return jsonDecode(resp.body) as Map<String, dynamic>;
  }

  static String _friendlyError(String body, int code) {
    try {
      final j = jsonDecode(body);
      if (j is Map && j['detail'] != null) return '${j['detail']}';
    } catch (_) {}
    return 'Error $code: ${body.length > 180 ? body.substring(0, 180) : body}';
  }

  static void toast(BuildContext context, Object message, {bool isError = false}) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$message'),
        backgroundColor: isError ? const Color(0xFFD6284F) : const Color(0xFF4B28C9),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
