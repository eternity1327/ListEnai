import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:listenai/services/local/speech.dart';

void main() {
  test('removes repeated phrases but keeps a double', () {
    expect(removeLoops('So, nang hiray na aks, nang hiray na aks, nang hiray na aks, nang hiray na aks. Okay'),
        'So, nang hiray na aks, nang hiray na aks, Okay');
    expect(removeLoops('BFS and DFS'), 'BFS and DFS');
  });

  test('shrinks the real Taglish class transcript', () {
    final file = File('../testdata/taglish_class.txt');
    if (!file.existsSync()) return;
    final text = file.readAsStringSync();
    final words = text.split(RegExp(r'\s+')).length;
    final clean = removeLoops(text).split(' ').length;
    expect(clean, lessThan(words ~/ 2));
  });
}
