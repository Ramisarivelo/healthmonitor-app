// mobile_flutter/lib/core/network/api_client.dart
// ✅ CORRECTION BUG-F02 : Méthode _handleResponse supprimée (inutilisée)

import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiClient {
  final String baseUrl;

  const ApiClient({required this.baseUrl});

  /// Expose un http.Client pour les repositories qui l'acceptent en paramètre.
  http.Client get httpClient => http.Client();

  Map<String, String> _headers(String? token) => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    if (token != null) 'Authorization': 'Bearer $token',
  };

  String _buildUrl(String path, Map<String, String>? queryParams) {
    final uri = Uri.parse('$baseUrl$path');
    if (queryParams != null && queryParams.isNotEmpty) {
      return uri.replace(queryParameters: queryParams).toString();
    }
    return uri.toString();
  }

  // ❌ _handleResponse SUPPRIMÉE (inutilisée)
  // La gestion des réponses est désormais effectuée dans les repositories
  // ou via des intercepteurs Dio pour les appels utilisant ApiService.

  Future<http.Response> get(
    String path, {
    String? token,
    Map<String, String>? queryParams,
  }) async {
    return http.get(
      Uri.parse(_buildUrl(path, queryParams)),
      headers: _headers(token),
    );
  }

  Future<http.Response> post(
    String path, {
    String? token,
    required Map<String, dynamic> body,
  }) async {
    return http.post(
      Uri.parse('$baseUrl$path'),
      headers: _headers(token),
      body: jsonEncode(body),
    );
  }

  Future<http.Response> put(
    String path, {
    String? token,
    required Map<String, dynamic> body,
  }) async {
    return http.put(
      Uri.parse('$baseUrl$path'),
      headers: _headers(token),
      body: jsonEncode(body),
    );
  }

  Future<http.Response> patch(
    String path, {
    String? token,
    required Map<String, dynamic> body,
  }) async {
    return http.patch(
      Uri.parse('$baseUrl$path'),
      headers: _headers(token),
      body: jsonEncode(body),
    );
  }

  Future<http.Response> delete(String path, {String? token}) async {
    return http.delete(Uri.parse('$baseUrl$path'), headers: _headers(token));
  }
}
