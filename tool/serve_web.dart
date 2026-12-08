// سيرفر بسيط لعرض نسخة الويب على شبكة البيت.
// التشغيل:  flutter build web   ثم   dart run tool/serve_web.dart [port]
import 'dart:io';

const _types = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'application/javascript',
  '.mjs': 'application/javascript',
  '.json': 'application/json',
  '.wasm': 'application/wasm',
  '.png': 'image/png',
  '.ico': 'image/x-icon',
  '.otf': 'font/otf',
  '.ttf': 'font/ttf',
  '.css': 'text/css',
};

Future<void> main(List<String> args) async {
  final port = args.isNotEmpty ? int.parse(args.first) : 8080;
  final root = Directory('build/web');
  if (!root.existsSync()) {
    stderr.writeln('شغّل "flutter build web" الأول.');
    exit(1);
  }
  final server = await HttpServer.bind(InternetAddress.anyIPv4, port);

  stdout.writeln('التطبيق شغال. افتح من الموبايل (على نفس الواي فاي):');
  for (final ni in await NetworkInterface.list(type: InternetAddressType.IPv4)) {
    for (final a in ni.addresses) {
      if (!a.isLoopback) stdout.writeln('  http://${a.address}:$port   (${ni.name})');
    }
  }
  stdout.writeln('للإيقاف: Ctrl+C');

  await for (final req in server) {
    var path = Uri.decodeComponent(req.uri.path);
    if (path == '/' || path.isEmpty) path = '/index.html';
    var file = File('${root.path}$path');
    if (path.contains('..') || !file.existsSync()) file = File('${root.path}/index.html');
    final dot = file.path.lastIndexOf('.');
    final ext = dot < 0 ? '' : file.path.substring(dot).toLowerCase();
    req.response.headers.contentType =
        ContentType.parse(_types[ext] ?? 'application/octet-stream');
    req.response.headers.set('Cache-Control', 'no-cache');
    await req.response.addStream(file.openRead());
    await req.response.close();
  }
}
