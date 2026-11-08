import 'dart:io';

import 'package:http/http.dart' as http;

import '../api.dart';

Future<String> download(Uri url, String path, String label, void Function(String) progress) async {
  final file = File(path);
  if (await file.exists()) return path;
  progress('Downloading $label (one time)...');
  final response = await http.Client().send(http.Request('GET', url));
  if (response.statusCode != 200) {
    throw ApiException('Could not download the $label. Connect to the internet once to set it up.');
  }
  final part = File('$path.part');
  final sink = part.openWrite();
  final total = response.contentLength ?? 0;
  var received = 0;
  var shown = -1;
  await for (final chunk in response.stream) {
    sink.add(chunk);
    received += chunk.length;
    final percent = total > 0 ? received * 100 ~/ total : 0;
    if (percent != shown) progress('Downloading $label $percent%');
    shown = percent;
  }
  await sink.close();
  await part.rename(path);
  return path;
}
