import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/session.dart';
import 'auth.dart';
import 'local_api.dart';

class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class Api {
  static const _baseUrl = String.fromEnvironment('SERVER_URL', defaultValue: 'http://127.0.0.1:8000');
  static const _wait = Duration(seconds: 90);
  static const privacyUrl = '$_baseUrl/privacy';

  static Map<String, String> get _headers => {
        if (Auth.idToken != null) 'Authorization': 'Bearer ${Auth.idToken}',
      };
  static Map<String, String> get _jsonHeaders => {..._headers, 'Content-Type': 'application/json'};

  static Future<List<Session>> sessions() async {
    final data = await _send(() => http.get(_uri('/sessions'), headers: _headers)) as List;
    return data.map((item) => Session.fromJson(item as Map<String, dynamic>)).toList();
  }

  static Future<Session> session(int id) => LocalApi.owns(id)
      ? LocalApi.session(id)
      : _session(() => http.get(_uri('/sessions/$id'), headers: _headers));

  static Future<Session> transcribe(int id) async {
    if (!LocalApi.owns(id)) {
      return _session(() => http.post(_uri('/sessions/$id/transcribe'), headers: _headers));
    }
    final title = (await LocalApi.session(id)).title;
    final path = await LocalApi.audioPath(id);
    final online = await _session(
      () async {
        final request = http.MultipartRequest('POST', _uri('/sessions'))
          ..headers.addAll(_headers)
          ..fields['title'] = title
          ..files.add(await http.MultipartFile.fromPath('file', path));
        return http.Response.fromStream(await request.send());
      },
      timeout: const Duration(minutes: 10),
    );
    await LocalApi.delete(id);
    return online;
  }

  static Future<Session> saveTranscript(int id, String transcript) => LocalApi.owns(id)
      ? LocalApi.saveTranscript(id, transcript)
      : _session(
        () => http.put(
          _uri('/sessions/$id/transcript'),
          headers: _jsonHeaders,
          body: jsonEncode({'transcript': transcript}),
        ),
      );

  static Future<Session> goOnline(int id) async {
    final session = await LocalApi.session(id);
    final online = await _session(
      () => http.post(
        _uri('/sessions/text'),
        headers: _jsonHeaders,
        body: jsonEncode({'title': session.title, 'transcript': session.transcript}),
      ),
    );
    await LocalApi.delete(id);
    return online;
  }

  static Future<Session> generate(int id, String mode, String level) => _session(
        () => http.post(
          _uri('/sessions/$id/generate'),
          headers: _jsonHeaders,
          body: jsonEncode({'mode': mode, 'level': level}),
        ),
      );

  static Future<List<(String, String)>> questions(int id) async {
    final data = await _send(() => http.get(_uri('/sessions/$id/questions'), headers: _headers)) as List;
    return [
      for (final item in data.cast<Map<String, dynamic>>())
        (item['question'] as String, item['answer'] as String),
    ];
  }

  static Future<String> ask(int id, String question) async {
    final data = await _send(
      () => http.post(
        _uri('/sessions/$id/ask'),
        headers: _jsonHeaders,
        body: jsonEncode({'question': question}),
      ),
      timeout: const Duration(minutes: 3),
    );
    return (data as Map<String, dynamic>)['answer'] as String;
  }

  static Future<void> report(int id, String reason, String content) => _send(
        () => http.post(
          _uri('/sessions/$id/report'),
          headers: _jsonHeaders,
          body: jsonEncode({
            'reason': reason,
            'content': content.length > 5000 ? content.substring(0, 5000) : content,
          }),
        ),
      );

  static Future<void> delete(int id) => LocalApi.owns(id)
      ? LocalApi.delete(id)
      : _send(() => http.delete(_uri('/sessions/$id'), headers: _headers));

  static Future<void> deleteAccountData() => _send(() => http.delete(_uri('/sessions'), headers: _headers));

  static Uri _uri(String path) => Uri.parse('$_baseUrl$path');

  static Future<Session> _session(
    Future<http.Response> Function() request, {
    Duration timeout = _wait,
  }) async {
    final data = await _send(request, timeout: timeout);
    return Session.fromJson(data as Map<String, dynamic>);
  }

  static Future<dynamic> _send(
    Future<http.Response> Function() request, {
    Duration timeout = _wait,
  }) async {
    var response = await _fetch(request, timeout);
    if (response.statusCode == 401 && Auth.enabled) {
      await Auth.refresh();
      response = await _fetch(request, timeout);
    }
    final body = _decode(utf8.decode(response.bodyBytes, allowMalformed: true));
    if (response.statusCode >= 400) {
      final detail = body is Map ? body['detail'] : null;
      throw ApiException(detail is String ? detail : 'Request failed (${response.statusCode}).');
    }
    return body;
  }

  static Future<http.Response> _fetch(
    Future<http.Response> Function() request,
    Duration timeout,
  ) async {
    try {
      return await request().timeout(timeout);
    } on SocketException {
      throw const ApiException('No connection to ListenAI. Check your internet and try again.');
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } on http.ClientException {
      throw const ApiException('No connection to ListenAI. Check your internet and try again.');
    }
  }

  static dynamic _decode(String text) {
    try {
      return jsonDecode(text);
    } on FormatException {
      return null;
    }
  }
}
