import 'package:flutter_test/flutter_test.dart';

import '../../scripts/check_coverage.dart';

/// Worked example of a fully covered file: two lines (both hit) and one
/// decision with two branches (both taken). Nothing here runs `flutter test`.
const _fullyCoveredLcov = <String>[
  'SF:/pkg/lib/features/home/home_viewmodel.dart',
  'DA:3,1',
  'DA:4,7',
  'BRDA:10,0,0,1',
  'BRDA:10,0,1,2',
  'end_of_record',
];

/// Same file with one uncovered line and every branch taken: 50% lines,
/// 100% branches.
const _uncoveredLineLcov = <String>[
  'SF:/pkg/lib/features/home/home_viewmodel.dart',
  'DA:3,1',
  'DA:4,0',
  'BRDA:10,0,1,1',
  'BRDA:10,0,2,3',
  'end_of_record',
];

/// Same file with every line covered, one branch never taken and one branch
/// never executed (`-`): 100% lines, 1 of 3 branches.
const _uncoveredBranchLcov = <String>[
  'SF:/pkg/lib/features/home/home_viewmodel.dart',
  'DA:3,1',
  'DA:4,4',
  'BRDA:10,0,0,1',
  'BRDA:10,0,1,0',
  'BRDA:10,0,2,-',
  'end_of_record',
];

void main() {
  group('evaluateGate', () {
    test('red suite keeps the gate red and still prints the report', () {
      final verdict = evaluateGate(
        testExitCode: 1,
        coverage: CoverageReport.fromLcov(_fullyCoveredLcov),
      );

      expect(verdict.exitCode, isNonZero);
      expect(verdict.output, contains('Coverage Report:'));
      expect(verdict.output, contains('100.00%'));
      expect(
        verdict.output,
        contains('FAIL: flutter test failed with exit code 1'),
      );
      expect(verdict.output, contains('Quality gate FAILED'));
    });

    test('green suite with full coverage keeps the gate green', () {
      final verdict = evaluateGate(
        testExitCode: 0,
        coverage: CoverageReport.fromLcov(_fullyCoveredLcov),
      );

      expect(verdict.exitCode, 0);
      expect(verdict.passed, isTrue);
      expect(verdict.output, contains('Quality gate PASSED'));
      expect(verdict.output, isNot(contains('FAIL:')));
    });

    test('green suite with an uncovered line fails the gate', () {
      final verdict = evaluateGate(
        testExitCode: 0,
        coverage: CoverageReport.fromLcov(_uncoveredLineLcov),
      );

      expect(verdict.exitCode, 1);
      expect(verdict.output, contains('FAIL: Line coverage 50.00% < 100.0%'));
      expect(verdict.output, contains('Quality gate FAILED'));
    });

    test('green suite with an untaken branch fails the gate', () {
      final verdict = evaluateGate(
        testExitCode: 0,
        coverage: CoverageReport.fromLcov(_uncoveredBranchLcov),
      );

      expect(verdict.exitCode, 1);
      expect(verdict.output, contains('FAIL: Branch coverage 33.33% < 100.0%'));
      expect(verdict.output, contains('Branches:  33.33% (1/3)'));
      expect(verdict.output, contains('Lines:     100.00% (2/2)'));
    });

    test('red suite is never reported as a passing gate', () {
      final verdict = evaluateGate(
        testExitCode: 2,
        coverage: CoverageReport.fromLcov(_uncoveredLineLcov),
      );

      expect(verdict.exitCode, isNonZero);
      expect(verdict.passed, isFalse);
      expect(verdict.output, contains('Quality gate FAILED'));
    });

    test('missing report still shows the verdict and fails the gate', () {
      final verdict = evaluateGate(testExitCode: 0, coverage: null);

      expect(verdict.exitCode, 1);
      expect(verdict.output, contains('Coverage Report: unavailable'));
      expect(verdict.output, contains('FAIL: coverage/lcov.info not found'));
      expect(verdict.output, contains('Quality gate FAILED'));
    });

    test('prints files, lines, branches and the threshold', () {
      final verdict = evaluateGate(
        testExitCode: 1,
        coverage: CoverageReport.fromLcov(_fullyCoveredLcov),
      );

      expect(verdict.output, contains('Files: 1 (after exclusions)'));
      expect(verdict.output, contains('Lines:     100.00% (2/2)'));
      expect(verdict.output, contains('Branches:  100.00% (2/2)'));
      expect(verdict.output, contains('Threshold: 100%'));
    });
  });

  group('CoverageReport.fromLcov', () {
    test('does not measure generated code, tests or listed files', () {
      final report = CoverageReport.fromLcov(const [
        'SF:/pkg/lib/features/home/home_viewmodel.g.dart',
        'DA:1,0',
        'end_of_record',
        'SF:/pkg/test/features/home/home_viewmodel_test.dart',
        'DA:1,0',
        'end_of_record',
        'SF:/pkg/lib/core/network/dio_client.dart',
        'DA:1,0',
        'end_of_record',
        'SF:/pkg/lib/features/home/home_viewmodel.dart',
        'DA:1,1',
        'end_of_record',
      ]);

      expect(report.files, 1);
      expect(report.linesTotal, 1);
      expect(report.linesHit, 1);
      expect(evaluateGate(testExitCode: 0, coverage: report).exitCode, 0);
    });
  });
}
