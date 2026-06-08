import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../domain/entities/design_project.dart';

/// 将本地照片上传至 Supabase Storage，返回可同步的公开 URL。
class PhotoStorageService {
  PhotoStorageService(this._client);

  static const bucket = 'project-photos';

  final SupabaseClient? _client;
  final _uuid = const Uuid();

  Future<DesignProject> uploadPhotosIfNeeded(DesignProject project) async {
    if (_client == null || project.photoPaths.isEmpty) return project;

    final uploaded = <String>[];
    for (final path in project.photoPaths) {
      if (_isRemoteUrl(path)) {
        uploaded.add(path);
        continue;
      }

      final file = File(path);
      if (!await file.exists()) continue;

      final url = await _uploadFile(
        file: file,
        remotePath:
            '${project.createdBy}/${project.id}/${_uuid.v4()}${p.extension(path)}',
      );
      uploaded.add(url ?? path);
    }

    if (uploaded.isEmpty) return project;

    var result = project.copyWith(photoPaths: uploaded);

    if (project.thumbnailPath != null &&
        !project.thumbnailPath!.startsWith('http') &&
        await File(project.thumbnailPath!).exists()) {
      final thumbUrl = await uploadThumbnail(result, File(project.thumbnailPath!));
      if (thumbUrl != null) {
        result = result.copyWith(thumbnailPath: thumbUrl);
      }
    }

    return result;
  }

  Future<String?> uploadThumbnail(DesignProject project, File file) async {
    if (_client == null) return null;
    return _uploadFile(
      file: file,
      remotePath: '${project.createdBy}/${project.id}/thumbnail.png',
    );
  }

  Future<String?> _uploadFile({
    required File file,
    required String remotePath,
  }) async {
    final client = _client;
    if (client == null) return null;
    try {
      await client.storage.from(bucket).upload(
            remotePath,
            file,
            fileOptions: const FileOptions(upsert: true),
          );
      return client.storage.from(bucket).getPublicUrl(remotePath);
    } catch (_) {
      return null;
    }
  }

  Future<void> deleteProjectPhotos(DesignProject project) async {
    final client = _client;
    if (client == null) return;

    final paths = <String>[];
    for (final url in project.photoPaths) {
      final path = _storagePathFromUrl(url);
      if (path != null) paths.add(path);
    }
    final thumbPath = project.thumbnailPath != null
        ? _storagePathFromUrl(project.thumbnailPath!)
        : null;
    if (thumbPath != null) paths.add(thumbPath);

    if (paths.isEmpty) return;

    try {
      await client.storage.from(bucket).remove(paths);
    } catch (_) {
      // Storage 清理失败不阻塞删除同步
    }
  }

  String? _storagePathFromUrl(String url) {
    if (!_isRemoteUrl(url)) return null;
    for (final marker in [
      '/object/public/$bucket/',
      '/object/sign/$bucket/',
      '/object/authenticated/$bucket/',
    ]) {
      final idx = url.indexOf(marker);
      if (idx != -1) {
        return Uri.decodeComponent(url.substring(idx + marker.length).split('?').first);
      }
    }
    return null;
  }

  bool _isRemoteUrl(String path) =>
      path.startsWith('http://') || path.startsWith('https://');
}
