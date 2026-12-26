import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

class LocalPhotoStorage {
  static Future<Directory> _folder() async {
    final documents = await getApplicationDocumentsDirectory();
    return Directory('${documents.path}/material_photos');
  }

  static Future<void> saveWithPhoto(
    String? draftPath,
    Future<void> Function(String? path) save,
  ) async {
    if (draftPath == null) {
      await save(null);
      return;
    }

    final folder = await _folder();
    final draft = File(draftPath);
    if (draft.parent.path == folder.path) {
      await save(draftPath);
      return;
    }

    await folder.create(recursive: true);
    final token = Random.secure().nextInt(1 << 32);
    final copy =
        File('${folder.path}/${DateTime.now().microsecondsSinceEpoch}_$token');
    try {
      await draft.copy(copy.path);
      await save(copy.path);
    } catch (_) {
      await _delete(copy);
      rethrow;
    }
  }

  static Future<void> deleteIfUnused(
    String? path,
    Future<bool> Function(String path) isInUse,
  ) async {
    if (path == null) return;
    try {
      final file = File(path);
      final folder = await _folder();
      if (file.parent.path == folder.path && !await isInUse(path)) {
        await _delete(file);
      }
    } catch (error) {
      debugPrint('Could not check unused photo: $error');
    }
  }

  static Future<void> _delete(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } on FileSystemException catch (error) {
      debugPrint('Could not clean up app photo: $error');
    }
  }
}
