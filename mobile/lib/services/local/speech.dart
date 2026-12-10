import 'package:whisper_ggml/whisper_ggml.dart';

import '../api.dart';
import 'download.dart';

const maxPhrase = 12;
const prompt =
    'Lecture sa klase, halo ang Tagalog at English. Okay class, ang topic natin today ay data types and expressions.';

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
  static const _model = WhisperModel.small;
  static final _whisper = WhisperController();

  static Future<String> transcribe(String path, void Function(String) progress) async {
    await download(_model.modelUri, await _whisper.getPath(_model), 'speech model', progress);
    progress('Transcribing...');
    final result = await _whisper.transcribe(
      model: _model,
      audioPath: path,
      lang: 'auto',
      initialPrompt: prompt,
      onProgress: (percent) => progress('Transcribing $percent%'),
    );
    if (result == null) throw const ApiException('The speech model could not read this audio.');
    return removeLoops(result.transcription.text);
  }
}
