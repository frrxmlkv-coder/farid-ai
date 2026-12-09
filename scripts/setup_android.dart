// Farid AI — android/ papkasini yaratish va sozlash (Windows, macOS, Linux).
// O'rnatilgan Flutter versiyangizga mos Gradle fayllarini `flutter create` o'zi yaratadi,
// mavjud lib/ va pubspec.yaml fayllariga tegmaydi.
//
// Ishga tushirish (farid_ai/ papkasidan):   dart run scripts/setup_android.dart
import 'dart:io';

Future<void> run(String cmd, List<String> args) async {
  stdout.writeln('> $cmd ${args.join(' ')}');
  final p = await Process.start(cmd, args, runInShell: true, mode: ProcessStartMode.inheritStdio);
  final code = await p.exitCode;
  if (code != 0) {
    stderr.writeln('❌ "$cmd" $code kodi bilan tugadi');
    exit(code);
  }
}

Future<void> main() async {
  final mainManifest = File('android/app/src/main/AndroidManifest.xml');
  final debugManifest = File('android/app/src/debug/AndroidManifest.xml');

  if (!mainManifest.existsSync()) {
    await run('flutter', ['create', '--org', 'uz.faridai', '--project-name', 'farid_ai', '--platforms', 'android', '.']);
  }

  // 1) Ilova nomi + release'da ham INTERNET ruxsati
  var m = mainManifest.readAsStringSync();
  m = m.replaceFirst(RegExp(r'android:label="[^"]*"'), 'android:label="Farid AI"');
  if (!m.contains('android.permission.INTERNET')) {
    m = m.replaceFirst('<application', '<uses-permission android:name="android.permission.INTERNET"/>\n    <application');
  }
  mainManifest.writeAsStringSync(m);

  // 2) Faqat DEBUG build'da http:// (lokal backend) ga ruxsat. Release faqat HTTPS.
  if (debugManifest.existsSync()) {
    var d = debugManifest.readAsStringSync();
    if (!d.contains('usesCleartextTraffic')) {
      d = d.replaceFirst('</manifest>', '    <application android:usesCleartextTraffic="true"/>\n</manifest>');
      debugManifest.writeAsStringSync(d);
    }
  }

  // 3) Ilova ikonkasi: assets/icon/ic_launcher_<density>.png -> mipmap-<density>/ic_launcher.png
  for (final density in ['mdpi', 'hdpi', 'xhdpi', 'xxhdpi', 'xxxhdpi']) {
    final src = File('assets/icon/ic_launcher_$density.png');
    final dir = Directory('android/app/src/main/res/mipmap-$density');
    if (src.existsSync() && dir.existsSync()) {
      src.copySync('${dir.path}/ic_launcher.png');
    }
  }

  // 4) Qorong'i splash ekran (ilova ochilayotganda oq ekran o'rniga)
  const splash = '''<?xml version="1.0" encoding="utf-8"?>
<layer-list xmlns:android="http://schemas.android.com/apk/res/android">
    <item><color android:color="#0A0A0F" /></item>
    <item>
        <bitmap android:gravity="center" android:src="@mipmap/ic_launcher" />
    </item>
</layer-list>
''';
  for (final d in ['drawable', 'drawable-v21']) {
    final f = File('android/app/src/main/res/$d/launch_background.xml');
    if (f.existsSync()) f.writeAsStringSync(splash);
  }

  // flutter create'ning namuna testi bizning ilovaga mos emas
  final sample = File('test/widget_test.dart');
  if (sample.existsSync()) sample.deleteSync();

  await run('flutter', ['pub', 'get']);
  stdout.writeln('\n✅ Android sozlandi. Endi:\n   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000');
}
