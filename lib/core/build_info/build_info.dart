/// Identifies the installed build, so bug reports can be matched with the code.
///
/// The commit and the date are injected at build time by the `Makefile`
/// (`--dart-define=GIT_SHA=...` and `--dart-define=BUILD_DATE=...`). Without
/// them (`flutter run`/`flutter test` raw), the commit is `dev` and the date is
/// omitted. This is the only place that reads those defines.
abstract class BuildInfo {
  /// App version, kept equal to `version` in `pubspec.yaml` (checked by test).
  static const String version = '1.0.0+1';

  static const String _devSha = 'dev';

  static const String gitSha = String.fromEnvironment(
    'GIT_SHA',
    defaultValue: _devSha,
  );

  static const String buildDate = String.fromEnvironment('BUILD_DATE');

  /// `version · sha · date` of this build.
  static String get label =>
      formatLabel(version: version, gitSha: gitSha, buildDate: buildDate);

  /// Formats the label of a build; an empty [gitSha] shows `dev` and an empty
  /// [buildDate] is omitted.
  static String formatLabel({
    required String version,
    required String gitSha,
    required String buildDate,
  }) {
    final parts = [
      version,
      gitSha.isEmpty ? _devSha : gitSha,
      if (buildDate.isNotEmpty) buildDate,
    ];
    return parts.join(' · ');
  }
}
