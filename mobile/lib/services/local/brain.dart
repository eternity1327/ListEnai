import 'dart:math';

import 'package:llamadart/llamadart.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';

import 'download.dart';

typedef Progress = void Function(String text);

class Brain {
  static const _modelUrl =
      'https://huggingface.co/unsloth/Qwen3-0.6B-GGUF/resolve/main/Qwen3-0.6B-Q4_K_M.gguf';
  static const _modelFile = 'qwen3-0.6b-q4_k_m.gguf';
  static const _contextTokens = 8192;
  static const _chunkWords = 2000;
  static const _condenseRounds = 3;
  static const _askWords = _chunkWords ~/ 2;
  static const _askParts = 2;
  static const _params = GenerationParams(maxTokens: 1024, temp: 0.3);

  static const _common = {
    'the', 'and', 'are', 'was', 'for', 'how', 'why', 'who', 'what', 'when', 'where', 'which',
    'does', 'did', 'can', 'with', 'that', 'this', 'from', 'about', 'between', 'difference',
    'explain', 'describe', 'mean', 'means', 'lecture', 'ano', 'ang', 'mga', 'yung', 'paano',
  };

  static const _grounding = 'Use only information supported by the transcript. '
      'If part of the transcript is unclear, say so instead of guessing. '
      'Write in the main language of the transcript. '
      'Use plain text only, with no Markdown symbols such as ** or #.';

  static const _levels = {
    'beginner': 'Explain like you are teaching a first-year student, with simple words.',
    'detailed': 'Give thorough explanations with correct terminology and show how concepts connect.',
    'exam': 'Focus on key facts, definitions, formulas, and common misconceptions for exam review.',
  };

  static const _askPrompt = 'You are ListenAI. Answer the student\'s question using only the transcript excerpts. '
      'If the excerpts do not cover it, say it was not discussed in the recording. '
      'Answer in a few clear sentences.';

  static const _notesPrompt = 'You are ListenAI. This is one part of a long recording. '
      'Write detailed bullet-point notes covering every concept, definition, example, '
      'formula, name, decision, action item, and deadline in this part.';

  static const _lessonPrompt = 'You are ListenAI. Turn the lecture transcript into a structured study lesson. '
      'Cover every topic from the start to the end of the transcript, in order, in at most 4 short sections. '
      'Use the transcript\'s examples for each section, or an empty string if it gives none.';

  static const _quizPrompt = 'You are ListenAI. Write a 5-question multiple-choice quiz about the lecture transcript. '
      'Each question has one correct answer and exactly three wrong but believable answers. '
      'Keep every answer short, under 15 words, and similar in length. '
      'Spread the questions across the whole transcript. '
      'Exactly one answer may be correct. Never use the words NOT or EXCEPT in a question. '
      'The explanation says why the correct answer is right, based on the transcript.';

  static const _meetingPrompt = 'You are ListenAI. Turn the meeting transcript into a meeting report. '
      'List only decisions, action items, owners, and deadlines that were actually stated. '
      'Put anything uncertain or incomplete in to_confirm.';

  static const _text = {'type': 'string'};

  static Map<String, dynamic> _object(Map<String, dynamic> properties) => {
        'type': 'object',
        'properties': properties,
        'required': properties.keys.toList(),
        'additionalProperties': false,
      };

  static Map<String, dynamic> _list(Map<String, dynamic> item, [int? count]) => {
        'type': 'array',
        'items': item,
        if (count != null) 'minItems': count,
        if (count != null) 'maxItems': count,
      };

  static final _lesson = _object({
    'title': _text,
    'overview': _text,
    'objectives': _list(_text),
    'sections': _list(_object({'heading': _text, 'explanation': _text, 'example': _text})),
    'key_terms': _list(_object({'term': _text, 'meaning': _text})),
    'remember': _list(_text),
  });

  static final _quiz = _object({
    'questions': _list(
      _object({'question': _text, 'correct': _text, 'wrong': _list(_text, 3), 'explanation': _text}),
      5,
    ),
  });

  static final _meeting = _object({
    'title': _text,
    'summary': _text,
    'points': _list(_text),
    'decisions': _list(_text),
    'action_items': _list(_text),
    'to_confirm': _list(_text),
  });

  static LlamaEngine? _engine;
  static Future<void> _queue = Future.value();

  static Future<T> _serial<T>(Future<T> Function() task) {
    final result = _queue.then((_) => task());
    _queue = result.then((_) {}, onError: (_) {});
    return result;
  }

  static Future<LlamaEngine> _load(Progress progress) async {
    if (_engine != null) return _engine!;
    final dir = await getApplicationSupportDirectory();
    final path = await download(Uri.parse(_modelUrl), join(dir.path, _modelFile), 'AI model', progress);
    progress('Loading AI model...');
    final engine = LlamaEngine(LlamaBackend());
    await engine.setModel(
      LlamaModel(ModelSource.path(path)),
      params: LlamaCppModelParams(contextSize: _contextTokens),
    );
    return _engine = engine;
  }

  static List<LlamaChatMessage> _messages(String system, String transcript) => [
        LlamaChatMessage.fromText(role: LlamaChatRole.system, text: '$system $_grounding'),
        LlamaChatMessage.fromText(role: LlamaChatRole.user, text: 'Transcript:\n$transcript /no_think'),
      ];

  static Future<String> _chat(String system, String transcript, Progress progress) => _serial(() async {
        final engine = await _load(progress);
        final reply = await engine.create(_messages(system, transcript), params: _params).text();
        return reply.split('</think>').last.replaceAll('‑', '-').trim();
      });

  static Future<Map<String, dynamic>> _json(
    String system,
    String transcript,
    Map<String, dynamic> schema,
    Progress progress,
  ) =>
      _serial(() async {
        final engine = await _load(progress);
        final output = LlamaStructuredOutput<Map<String, dynamic>>.jsonSchema(
          schema: schema,
          decoder: (json) => json,
        );
        return engine.createStructuredJson(_messages(system, transcript), output: output, params: _params);
      });

  static List<String> _split(String text, [int size = _chunkWords]) {
    final words = text.split(RegExp(r'\s+')).where((word) => word.isNotEmpty).toList();
    return [
      for (var i = 0; i < words.length; i += size) words.sublist(i, min(i + size, words.length)).join(' '),
    ];
  }

  static String _relevant(String transcript, String question) {
    final keywords = RegExp(r'\w+')
        .allMatches(question.toLowerCase())
        .map((match) => match[0]!)
        .where((word) => word.length > 2 && !_common.contains(word))
        .toSet();
    final parts = _split(transcript, _askWords);
    int score(String part) {
      final lower = part.toLowerCase();
      return keywords.fold(0, (sum, word) => sum + word.allMatches(lower).length);
    }

    final best = ([...parts]..sort((a, b) => score(b) - score(a))).take(_askParts).toSet();
    return parts.where(best.contains).join('\n\n');
  }

  static Future<String> answer(String transcript, String question) =>
      _chat(_askPrompt, '${_relevant(transcript, question)}\n\nQuestion: $question', (_) {});

  static Future<String> _takeNotes(String text, Progress progress) async {
    final parts = _split(text);
    final budget = '$_notesPrompt Keep these notes under ${_chunkWords ~/ (parts.length + 1)} words.';
    final notes = <String>[];
    for (var number = 1; number <= parts.length; number++) {
      progress('Reading part $number of ${parts.length}...');
      notes.add('Part $number:\n${await _chat(budget, parts[number - 1], progress)}');
    }
    return notes.join('\n\n');
  }

  static Future<String> _condense(String transcript, Progress progress) async {
    var text = transcript;
    for (var round = 0; round < _condenseRounds; round++) {
      if (_split(text).length <= 1) break;
      text = await _takeNotes(text, progress);
    }
    return text;
  }

  static Map<String, dynamic> _toQuestion(Map<String, dynamic> item) {
    final correct = item['correct'] as String;
    final choices = [correct, ...List<String>.from(item['wrong'] as List)]..shuffle();
    return {
      'question': item['question'],
      'choices': choices,
      'answer': choices.indexOf(correct),
      'explanation': item['explanation'],
    };
  }

  static Future<Map<String, dynamic>> report(
    String transcript,
    String mode,
    String level,
    Progress progress,
  ) async {
    await _serial(() => _load(progress));
    final source = await _condense(transcript, progress);
    if (mode == 'meeting') {
      progress('Writing the meeting report...');
      return {'type': 'meeting', ...await _json(_meetingPrompt, source, _meeting, progress)};
    }
    progress('Writing the lesson...');
    final lesson = await _json('$_lessonPrompt ${_levels[level]}', source, _lesson, progress);
    progress('Writing the quiz...');
    final quiz = await _json(_quizPrompt, source, _quiz, progress);
    final questions = (quiz['questions'] as List).cast<Map<String, dynamic>>().map(_toQuestion).toList();
    return {'type': 'lesson', 'level': level, ...lesson, 'quiz': questions};
  }
}
