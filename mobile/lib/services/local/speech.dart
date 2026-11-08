import 'package:whisper_ggml/whisper_ggml.dart';

import '../api.dart';
import 'download.dart';

class Speech {
  static const _model = WhisperModel.base;
  static final _whisper = WhisperController();

  static Future<String> transcribe(String path, void Function(String) progress) async {
    await download(_model.modelUri, await _whisper.getPath(_model), 'speech model', progress);
    progress('Transcribing...');
    final result = await _whisper.transcribe(
      model: _model,
      audioPath: path,
      lang: 'auto',
      onProgress: (percent) => progress('Transcribing $percent%'),
    );
    if (result == null) throw const ApiException('The speech model could not read this audio.');
    return result.transcription.text.trim();
  }
}
