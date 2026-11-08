import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';

import '../models/session.dart';
import 'api.dart';
import 'local/brain.dart';
import 'local/speech.dart';
import 'local/store.dart';

class LocalApi {
  static const _busy = {'transcribing', 'generating'};

  static Future<List<Session>> sessions() async => (await Store.sessions()).map(Session.fromJson).toList();

  static Future<Session> session(int id) async => Session.fromJson(await Store.find(id));

  static Future<Session> upload(String title, String path) async {
    if (title.trim().isEmpty) throw const ApiException('Title is required.');
    final dir = await getApplicationDocumentsDirectory();
    final name = 'audio_${DateTime.now().millisecondsSinceEpoch}${extension(path)}';
    final copy = await File(path).copy(join(dir.path, name));
    final id = await Store.addSession(title.trim(), copy.path);
    return transcribe(id);
  }

  static Future<Session> transcribe(int id) async {
    final session = await _idle(id);
    final path = session['audio_path'] as String;
    if (!File(path).existsSync()) {
      throw const ApiException('The audio is no longer on this phone. Record or upload it again.');
    }
    await Store.update(id, {'status': 'transcribing', 'error': null, 'progress': null});
    _runTranscription(id, path);
    return LocalApi.session(id);
  }

  static Future<Session> saveTranscript(int id, String transcript) async {
    final session = await _idle(id);
    final status = session['status'] == 'uploaded' ? 'transcribed' : session['status'];
    await Store.update(id, {'transcript': transcript.trim(), 'status': status});
    return LocalApi.session(id);
  }

  static Future<Session> generate(int id, String mode, String level) async {
    final session = await _idle(id);
    final transcript = session['transcript'] as String?;
    if (transcript == null || transcript.isEmpty) throw const ApiException('Transcribe the audio first.');
    final fallback = session['report'] == null ? 'transcribed' : 'ready';
    await Store.update(id, {'status': 'generating', 'error': null, 'progress': null, 'mode': mode, 'level': level});
    _runGeneration(id, transcript, mode, level, fallback);
    return LocalApi.session(id);
  }

  static Future<List<(String, String)>> questions(int id) async => [
        for (final row in await Store.questions(id)) (row['question'] as String, row['answer'] as String),
      ];

  static Future<String> ask(int id, String question) async {
    final transcript = (await Store.find(id))['transcript'] as String?;
    if (transcript == null || transcript.isEmpty) throw const ApiException('Transcribe the audio first.');
    final answer = await Brain.answer(transcript, question.trim());
    await Store.addQuestion(id, question.trim(), answer);
    return answer;
  }

  static Future<void> delete(int id) async {
    final session = await _idle(id);
    final audio = File(session['audio_path'] as String);
    if (audio.existsSync()) await audio.delete();
    await Store.delete(id);
  }

  static Future<Map<String, dynamic>> _idle(int id) async {
    final session = await Store.find(id);
    if (_busy.contains(session['status'])) throw const ApiException('This session is still processing.');
    return session;
  }

  static void Function(String) _tracker(int id) => (text) => Store.update(id, {'progress': text});

  static Future<void> _runTranscription(int id, String path) async {
    try {
      final text = await Speech.transcribe(path, _tracker(id));
      if (text.isEmpty) throw const ApiException('No speech was detected in this recording.');
      await Store.update(id, {'transcript': text, 'status': 'transcribed', 'progress': null});
      await File(path).delete();
    } catch (error) {
      await Store.update(id, {'status': 'uploaded', 'error': 'Transcription failed: $error', 'progress': null});
    }
  }

  static Future<void> _runGeneration(int id, String transcript, String mode, String level, String fallback) async {
    try {
      final report = await Brain.report(transcript, mode, level, _tracker(id));
      await Store.update(id, {'report': jsonEncode(report), 'status': 'ready', 'progress': null});
    } catch (error) {
      await Store.update(id, {'status': fallback, 'error': 'Generation failed: $error', 'progress': null});
    }
  }
}
