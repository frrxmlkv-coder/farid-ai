// Farid AI — APK / AAB yig'ish (Windows, macOS, Linux).
//
//   dart run scripts/build_apk.dart debug
//   dart run scripts/build_apk.dart release https://api.sizning-domen.uz
//   dart run scripts/build_apk.dart aab     https://api.sizning-domen.uz
//
// Natija: dist/Farid_AI.apk (release), dist/Farid_AI-debug.apk, dist/Farid_AI.aab
import 'dart:io';

Future<void> main(List<String> args) async {
  final mode = args.isNotEmpty ? args[0] : 'debug';
  final api = args.length > 1 ? args[1] : 'http://10.0.2.2:8000';

  if (mode != 'debug' && !api.startsWith('https://')) {
    stderr.writeln('❌ Release/AAB uchun backend manzili https:// bilan boshlanishi kerak.');
    exit(1);
  }

  final (List<String> flutterArgs, String output, String target) = switch (mode) {
    'debug' => (['build', 'apk', '--debug'], 'build/app/outputs/flutter-apk/app-debug.apk', 'dist/Farid_AI-debug.apk'),
    'release' => (['build', 'apk', '--release'], 'build/app/outputs/flutter-apk/app-release.apk', 'dist/Farid_AI.apk'),
    'aab' => (['build', 'appbundle', '--release'], 'build/app/outputs/bundle/release/app-release.aab', 'dist/Farid_AI.aab'),
    _ => throw ArgumentError('Rejim: debug | release | aab'),
  };

  final p = await Process.start('flutter', [...flutterArgs, '--dart-define=API_BASE_URL=$api'],
      runInShell: true, mode: ProcessStartMode.inheritStdio);
  final code = await p.exitCode;
  if (code != 0) exit(code);

  Directory('dist').createSync(recursive: true);
  File(output).copySync(target);
  stdout.writeln('\n✅ Tayyor: $target');
}
