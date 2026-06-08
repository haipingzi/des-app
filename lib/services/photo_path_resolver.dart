import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// 将远程照片 URL 缓存到本地临时文件，供 OpenGL / 校准 UI 使用。
class PhotoPathResolver {
  static Future<String> resolve(String path) async {
    if (!_isRemote(path)) return path;

    final dir = await getTemporaryDirectory();
    final fileName = 'photo_${path.hashCode.abs()}${p.extension(Uri.parse(path).path)}';
    if (fileName.endsWith('.')) {
      final file = File(p.join(dir.path, '${fileName}jpg'));
      return _download(path, file);
    }
    final file = File(p.join(dir.path, fileName));
    if (await file.exists() && await file.length() > 0) return file.path;
    return _download(path, file);
  }

  static bool _isRemote(String path) =>
      path.startsWith('http://') || path.startsWith('https://');

  static Future<String> _download(String url, File file) async {
    final response = await http.get(Uri.parse(url));
    if (response.statusCode != 200) return url;
    await file.writeAsBytes(response.bodyBytes);
    return file.path;
  }
}
