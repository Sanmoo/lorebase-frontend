import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lorebase/core/build_info/build_info.dart';

void main() {
  group('BuildInfo.formatLabel', () {
    test('joins version, sha and date with a middle dot', () {
      expect(
        BuildInfo.formatLabel(
          version: '1.0.0+1',
          gitSha: 'abc1234',
          buildDate: '2026-12-08T09:30:00Z',
        ),
        '1.0.0+1 · abc1234 · 2026-12-08T09:30:00Z',
      );
    });

    test('omits the date when it is empty', () {
      expect(
        BuildInfo.formatLabel(
          version: '1.0.0+1',
          gitSha: 'abc1234',
          buildDate: '',
        ),
        '1.0.0+1 · abc1234',
      );
    });

    test('shows dev when the sha is empty', () {
      expect(
        BuildInfo.formatLabel(version: '1.0.0+1', gitSha: '', buildDate: ''),
        '1.0.0+1 · dev',
      );
    });
  });

  group('BuildInfo without --dart-define', () {
    test('falls back to dev and no date', () {
      expect(BuildInfo.gitSha, 'dev');
      expect(BuildInfo.buildDate, '');
      expect(BuildInfo.label, '1.0.0+1 · dev');
    });

    test('version constant matches pubspec.yaml', () {
      final pubspec = File('pubspec.yaml').readAsLinesSync();
      final versionLine = pubspec.firstWhere((l) => l.startsWith('version:'));
      expect(
        BuildInfo.version,
        versionLine.substring('version:'.length).trim(),
      );
    });
  });
}
