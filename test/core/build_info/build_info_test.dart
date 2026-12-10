import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lorebase/core/build_info/build_info.dart';

void main() {
  group('BuildInfo.formatLabel', () {
    test('joins version, sha and date', () {
      expect(
        BuildInfo.formatLabel(
          version: '1.0.0+1',
          gitSha: 'abc1234',
          buildDate: '2026-12-10T12:00:00Z',
        ),
        '1.0.0+1 · abc1234 · 2026-12-10T12:00:00Z',
      );
    });

    test('omits an empty date', () {
      expect(
        BuildInfo.formatLabel(
          version: '1.0.0+1',
          gitSha: 'abc1234',
          buildDate: '',
        ),
        '1.0.0+1 · abc1234',
      );
    });

    test('shows dev for an empty sha', () {
      expect(
        BuildInfo.formatLabel(version: '1.0.0+1', gitSha: '', buildDate: ''),
        '1.0.0+1 · dev',
      );
    });
  });

  group('BuildInfo without defines', () {
    test('sha falls back to dev and date is empty', () {
      expect(BuildInfo.gitSha, 'dev');
      expect(BuildInfo.buildDate, '');
      expect(BuildInfo.label, '${BuildInfo.version} · dev');
    });

    test('version matches pubspec.yaml', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      final match = RegExp(
        r'^version:\s*(\S+)\s*$',
        multiLine: true,
      ).firstMatch(pubspec);
      expect(match?.group(1), BuildInfo.version);
    });
  });
}
