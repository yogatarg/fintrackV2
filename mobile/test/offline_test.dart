// test/offline_test.dart
//
// FinTrack has zero network/HTTP dependencies — Dio and the entire network
// layer were removed during the offline-first migration (Fase 3). This is a
// static regression guard for that, not a live "toggle WiFi off" simulation:
// `flutter_tester` never has a reachable network stack anyway, so every
// other widget test in this suite already implicitly proves the app works
// without one.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('lib/ contains no dio, http, or Connectivity imports', () {
    final libDir = Directory('lib');
    final offendingFiles = <String>[];

    for (final entity in libDir.listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final content = entity.readAsStringSync();
      final hasNetworkImport =
          content.contains("import 'package:dio") ||
          content.contains('import "package:dio') ||
          content.contains("import 'package:http/") ||
          content.contains('import "package:http/') ||
          content.contains('Connectivity');
      if (hasNetworkImport) {
        offendingFiles.add(entity.path);
      }
    }

    expect(
      offendingFiles,
      isEmpty,
      reason: 'Found network-dependent imports in: $offendingFiles',
    );
  });
}
