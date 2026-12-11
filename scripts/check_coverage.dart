import 'dart:convert';
import 'dart:io';

/// Line and branch coverage the gate requires, after exclusions.
const double coverageThreshold = 100.0;

/// What the coverage gate measures, read from an `lcov.info` file.
///
/// Counts are already filtered by `_isExcluded`: files the build generates,
/// the tests themselves and the file list documented in `AGENTS.md` do not
/// count. The report and the verdict are both derived from this, so the
/// numbers a red gate prints are the numbers the gate judged.
class CoverageReport {
  const CoverageReport({
    required this.files,
    required this.linesHit,
    required this.linesTotal,
    required this.branchesHit,
    required this.branchesTotal,
  });

  /// Reads the measurements out of the lines of an `lcov.info` file.
  factory CoverageReport.fromLcov(List<String> lcovLines) {
    var files = 0;
    var linesHit = 0;
    var linesTotal = 0;
    var branchesHit = 0;
    var branchesTotal = 0;
    var inExcludedFile = false;

    for (final line in lcovLines) {
      if (line.startsWith('SF:')) {
        inExcludedFile = _isExcluded(line.substring(3));
        if (!inExcludedFile) files++;
      } else if (inExcludedFile) {
        continue;
      } else if (line.startsWith('DA:')) {
        linesTotal++;
        final hit = int.tryParse(line.split(',').last);
        if (hit != null && hit > 0) linesHit++;
      } else if (line.startsWith('BRDA:')) {
        branchesTotal++;
        final parts = line.split(',');
        if (parts.length >= 4) {
          final taken = parts[3].trim();
          if (taken != '-' && int.tryParse(taken) != 0) branchesHit++;
        }
      }
    }

    return CoverageReport(
      files: files,
      linesHit: linesHit,
      linesTotal: linesTotal,
      branchesHit: branchesHit,
      branchesTotal: branchesTotal,
    );
  }

  /// Measured files, after exclusions.
  final int files;

  final int linesHit;
  final int linesTotal;
  final int branchesHit;
  final int branchesTotal;

  double get linePercent =>
      linesTotal > 0 ? (linesHit / linesTotal) * 100 : 100.0;

  double get branchPercent =>
      branchesTotal > 0 ? (branchesHit / branchesTotal) * 100 : 100.0;

  /// The report itself, printed on every run so a red gate still shows what
  /// the coverage was.
  List<String> get summary => [
    'Coverage Report:',
    '  Files: $files (after exclusions)',
    '',
    '  Lines:     ${linePercent.toStringAsFixed(2)}% ($linesHit/$linesTotal)',
    '  Branches:  ${branchPercent.toStringAsFixed(2)}%'
        ' ($branchesHit/$branchesTotal)',
    '',
    'Threshold: ${coverageThreshold.toStringAsFixed(0)}%',
  ];
}

/// What the gate shows and the exit code it returns.
class GateVerdict {
  const GateVerdict({required this.exitCode, required this.output});

  final int exitCode;

  /// Everything the gate prints: the coverage report first, then each reason
  /// the gate failed, then the verdict.
  final String output;

  bool get passed => exitCode == 0;
}

/// Decides the gate from the test result and the coverage report.
///
/// The report is printed whatever the outcome: a red suite never hides the
/// coverage numbers, and a coverage miss never hides the test result. The
/// exit code is 0 only when the suite passed and both metrics reach
/// [coverageThreshold]; a red suite keeps its own exit code, so no path turns
/// a failing suite into a green gate.
GateVerdict evaluateGate({
  required int testExitCode,
  CoverageReport? coverage,
}) {
  final failures = <String>[];

  if (testExitCode != 0) {
    failures.add('FAIL: flutter test failed with exit code $testExitCode');
  }
  if (coverage == null) {
    failures.add('FAIL: coverage/lcov.info not found after the test run');
  } else {
    _checkMetric('Line', coverage.linePercent, failures);
    _checkMetric('Branch', coverage.branchPercent, failures);
  }

  final exitCode = testExitCode != 0
      ? testExitCode
      : (failures.isEmpty ? 0 : 1);

  final output = [
    if (coverage != null)
      ...coverage.summary
    else
      'Coverage Report: unavailable',
    if (failures.isNotEmpty) ...['', ...failures],
    '',
    exitCode == 0 ? 'Quality gate PASSED' : 'Quality gate FAILED',
  ].join('\n');

  return GateVerdict(exitCode: exitCode, output: output);
}

void _checkMetric(String name, double pct, List<String> failures) {
  if (pct < coverageThreshold) {
    failures.add(
      'FAIL: $name coverage ${pct.toStringAsFixed(2)}% < '
      '${coverageThreshold.toStringAsFixed(1)}%',
    );
  }
}

Future<void> main(List<String> args) async {
  final lcovFile = File('${Directory.current.path}/coverage/lcov.info');
  // A previous run's report must never pass for this one: when the suite dies
  // before writing coverage, the gate says the report is unavailable.
  if (lcovFile.existsSync()) lcovFile.deleteSync();

  final testProcess = await Process.start('flutter', [
    'test',
    '--coverage',
    '--branch-coverage',
  ]);
  testProcess.stdout.transform(utf8.decoder).listen(stdout.write);
  testProcess.stderr.transform(utf8.decoder).listen(stderr.write);
  final testExitCode = await testProcess.exitCode;

  final coverage = lcovFile.existsSync()
      ? CoverageReport.fromLcov(await lcovFile.readAsLines())
      : null;
  final verdict = evaluateGate(testExitCode: testExitCode, coverage: coverage);

  stderr.writeln('');
  stderr.writeln(verdict.output);
  exit(verdict.exitCode);
}

/// Files the gate does not measure: generated code, the tests themselves and
/// the hand-written exclusion list documented in `AGENTS.md`.
bool _isExcluded(String filePath) {
  if (filePath.endsWith('.g.dart') || filePath.endsWith('.freezed.dart')) {
    return true;
  }
  if (filePath.contains('/test/')) return true;
  if (filePath.endsWith('api_constants.dart')) return true;
  if (filePath.endsWith('core_providers.dart')) return true;
  if (filePath.endsWith('app_theme.dart')) return true;
  if (filePath.endsWith('dio_client.dart')) return true;
  if (filePath.endsWith('auth_repository.dart')) return true;
  if (filePath.endsWith('auth_interceptor.dart')) return true;
  if (filePath.endsWith('cache_entry.dart')) return true;
  if (filePath.endsWith('cache_providers.dart')) return true;
  if (filePath.endsWith('cache_service.dart')) return true;
  if (filePath.endsWith('locale_provider.dart')) return true;
  if (filePath.endsWith('error_interceptor.dart')) return true;
  if (filePath.endsWith('locale_interceptor.dart')) return true;
  if (filePath.endsWith('exceptions.dart')) return true;
  if (filePath.endsWith('failures.dart')) return true;
  if (filePath.endsWith('redacting_log_interceptor.dart')) return true;
  if (filePath.endsWith('avatar_image_picker.dart')) return true;
  if (filePath.endsWith('social_repository.dart')) return true;
  if (filePath.endsWith('social_avatar_viewmodel.dart')) return true;
  if (filePath.endsWith('public_media_list_section.dart')) return true;
  if (filePath.endsWith('tracking_list_viewmodel.dart')) return true;
  if (filePath.endsWith('dashboard_viewmodel.dart')) return true;
  return false;
}
