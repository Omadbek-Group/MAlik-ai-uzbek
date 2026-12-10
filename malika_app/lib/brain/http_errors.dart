import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'llm_provider.dart';

/// HTTP holat kodini [LlmException] ga aylantiradi.
Future<LlmException> errorFromResponse(http.StreamedResponse res) async {
  String detail = '';
  try {
    detail = await res.stream.transform(utf8.decoder).join();
  } catch (_) {}
  final code = switch (res.statusCode) {
    401 || 403 => 'auth',
    429 => 'rate',
    _ => 'server',
  };
  return LlmException(code, 'HTTP ${res.statusCode} $detail'.trim());
}

/// Tarmoq xatolarini [LlmException('network')] ga o'raydi.
Future<http.StreamedResponse> sendOrNetworkError(
  http.Client client,
  http.BaseRequest req,
) async {
  try {
    return await client.send(req);
  } on SocketException catch (e) {
    throw LlmException('network', e.message);
  } on http.ClientException catch (e) {
    throw LlmException('network', e.message);
  }
}
