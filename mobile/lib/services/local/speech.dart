import 'dart:io';

import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:whisper_ggml/whisper_ggml.dart';

import 'download.dart';

const maxPhrase = 12;

String wordKey(String word) => word.toLowerCase().replaceAll(RegExp(r'[^\w]', unicode: true), '');

bool repeats(List<String> keys, int size) {
  if (keys.length < size * 3) return false;
  for (var i = 1; i <= size; i++) {
    final last = keys[keys.length - i];
    if (keys[keys.length - i - size] != last || keys[keys.length - i - size * 2] != last) return false;
  }
  return true;
}

String removeLoops(String text) {
  final words = <String>[];
  final keys = <String>[];
  for (final word in text.split(RegExp(r'\s+')).where((word) => word.isNotEmpty)) {
    words.add(word);
    keys.add(wordKey(word));
    for (var size = 1; size <= maxPhrase; size++) {
      if (repeats(keys, size)) {
        words.removeRange(words.length - size, words.length);
        keys.removeRange(keys.length - size, keys.length);
        break;
      }
    }
  }
  return words.join(' ');
}

class Speech {
  static const _modelUrl = 'https://huggingface.co/ggerganov/whisper.cpp/resolve/main/$_modelFile';
  static const _modelFile = 'ggml-small-q8_0.bin';
  static const _oldModelFile = 'ggml-small.bin';

  static Future<String> transcribe(String path, void Function(String) progress) async {
    final dir = await getApplicationSupportDirectory();
    final model = await download(Uri.parse(_modelUrl), join(dir.path, _modelFile), 'speech model', progress);
    await _deleteIfExists(join(dir.path, _oldModelFile));
    progress('Transcribing...');
    try {
      final result = await const Whisper(model: WhisperModel.small).transcribe(
        modelPath: model,
        transcribeRequest: TranscribeRequest(
          audio: path,
          language: 'auto',
          maxContext: 0,
          suppressNonSpeechTokens: true,
        ),
        onProgress: (percent) => progress('Transcribing $percent%'),
      );
      return removeLoops(result.text);
    } finally {
      await _deleteIfExists('$path.wav');
    }
  }

  static Future<void> _deleteIfExists(String path) async {
    final file = File(path);
    if (await file.exists()) await file.delete();
  }
}
