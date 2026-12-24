import 'dart:io';

import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';

import '../models/session.dart';
import 'api.dart';
import 'local/speech.dart';
import 'local/store.dart';

class LocalApi {
  static bool owns(int id) => id < 0;

  static Session _session(Map<String, dynamic> row) => Session.fromJson({...row, 'id': -(row['id'] as int)});

  static Future<List<Session>> sessions() async => (await Store.sessions()).map(_session).toList();

  static Future<Session> session(int id) async => _session(await Store.find(-id));

  static Future<Session> add(String title, String path) async {
    final dir = await getApplicationDocumentsDirectory();
    final name = 'audio_${DateTime.now().millisecondsSinceEpoch}${extension(path)}';
    final copy = await File(path).copy(join(dir.path, name));
    return session(-await Store.addSession(title.trim(), copy.path));
  }

  static Future<String> audioPath(int id) async {
    final path = (await Store.find(-id))['audio_path'] as String;
    if (File(path).existsSync()) return path;
    throw const ApiException('The audio is no longer on this phone. Record or upload it again.');
  }

  static Future<Session> transcribe(int id) async {
    final path = await audioPath(id);
    await Store.update(-id, {'status': 'transcribing', 'error': null, 'progress': null});
    _runTranscription(-id, path);
    return session(id);
  }

  static Future<Session> saveTranscript(int id, String transcript) async {
    await Store.update(-id, {'transcript': transcript.trim()});
    return session(id);
  }

  static Future<void> delete(int id) async {
    if ((await session(id)).isBusy) throw const ApiException('This session is still processing.');
    final path = (await Store.find(-id))['audio_path'] as String;
    for (final file in [File(path), File('$path.wav')]) {
      if (file.existsSync()) await file.delete();
    }
    await Store.delete(-id);
  }

  static Future<void> _runTranscription(int row, String path) async {
    try {
      final text = await Speech.transcribe(path, (text) => Store.update(row, {'progress': text}));
      if (text.isEmpty) throw const ApiException('No speech was detected in this recording.');
      await Store.update(row, {'transcript': text, 'status': 'transcribed', 'progress': null});
      await File(path).delete();
    } catch (error) {
      await Store.update(row, {'status': 'uploaded', 'error': 'Transcription failed: $error', 'progress': null});
    }
  }
}
