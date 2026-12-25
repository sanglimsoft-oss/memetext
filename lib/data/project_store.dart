import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:memetext_core/memetext_core.dart';
import 'package:path_provider/path_provider.dart';

/// One saved work, as listed on the home screen.
class ProjectSummary {
  const ProjectSummary(this.id, this.updated, this.thumbnail);

  final String id;
  final DateTime updated;
  final Uint8List? thumbnail;
}

/// Keeps each work as `meme.json` plus copies of its pictures.
abstract class ProjectStore {
  Future<List<ProjectSummary>> list();
  Future<MemeProject> read(String id);
  Future<void> write(String id, MemeProject project);
  Future<void> writeThumbnail(String id, Uint8List png);

  /// Copies a picture into the work and returns the name to store in a panel.
  Future<String> addImage(String id, Uint8List bytes);
  Future<Uint8List> readImage(String id, String name);

  /// Drops pictures that [project] no longer uses.
  Future<void> prune(String id, MemeProject project);
  Future<void> delete(String id);

  /// Copies a work with its pictures and returns the new id.
  Future<String> duplicate(String id);
}

String newId() => DateTime.now().microsecondsSinceEpoch.toString();

class FileProjectStore implements ProjectStore {
  FileProjectStore(this._root);

  final Future<Directory> Function() _root;

  Future<Directory> _dir(String id) async =>
      Directory('${(await _root()).path}/projects/$id');

  Future<File> _file(String id, String name) async =>
      File('${(await _dir(id)).path}/$name');

  /// Writes beside the target and renames, so a crash cannot truncate it.
  Future<void> _replace(File file, List<int> bytes) async {
    await file.parent.create(recursive: true);
    final temp = File('${file.path}.tmp');
    await temp.writeAsBytes(bytes, flush: true);
    await temp.rename(file.path);
  }

  @override
  Future<List<ProjectSummary>> list() async {
    final dir = Directory('${(await _root()).path}/projects');
    if (!await dir.exists()) return [];
    final result = <ProjectSummary>[];
    await for (final entry in dir.list()) {
      if (entry is! Directory) continue;
      final json = File('${entry.path}/${MemeProject.fileName}');
      if (!await json.exists()) continue;
      final thumb = File('${entry.path}/thumb.png');
      try {
        result.add(
          ProjectSummary(
            entry.uri.pathSegments.lastWhere((s) => s.isNotEmpty),
            await json.lastModified(),
            await thumb.exists() ? await thumb.readAsBytes() : null,
          ),
        );
      } on FileSystemException {
        // One unreadable work must not hide the others.
      }
    }
    result.sort((a, b) => b.updated.compareTo(a.updated));
    return result;
  }

  @override
  Future<MemeProject> read(String id) async {
    final file = await _file(id, MemeProject.fileName);
    return MemeProject.decode(await file.readAsString());
  }

  @override
  Future<void> write(String id, MemeProject project) async => _replace(
    await _file(id, MemeProject.fileName),
    const Utf8Encoder().convert(project.encode()),
  );

  @override
  Future<void> writeThumbnail(String id, Uint8List png) async {
    // A thumbnail finishing after a delete must not bring the folder back.
    if (await (await _dir(id)).exists()) {
      await _replace(await _file(id, 'thumb.png'), png);
    }
  }

  @override
  Future<String> addImage(String id, Uint8List bytes) async {
    final name = 'image_${newId()}';
    await _replace(await _file(id, name), bytes);
    return name;
  }

  @override
  Future<Uint8List> readImage(String id, String name) async {
    // Panel names come from a file, so keep them inside the project folder.
    if (name.contains('/') || name.contains('..')) {
      throw const FormatException('bad image name');
    }
    return (await _file(id, name)).readAsBytes();
  }

  @override
  Future<void> prune(String id, MemeProject project) async {
    final dir = await _dir(id);
    if (!await dir.exists()) return;
    final used = {for (final p in project.panels) p.image};
    await for (final entry in dir.list()) {
      final name = entry.uri.pathSegments.last;
      if (name.startsWith('image_') && !used.contains(name)) {
        await entry.delete();
      }
    }
  }

  @override
  Future<void> delete(String id) async {
    final dir = await _dir(id);
    if (await dir.exists()) await dir.delete(recursive: true);
  }

  @override
  Future<String> duplicate(String id) async {
    final copy = newId();
    final from = await _dir(id), to = await _dir(copy);
    await to.create(recursive: true);
    try {
      File? project;
      await for (final entry in from.list()) {
        final name = entry.uri.pathSegments.last;
        if (entry is! File || name.endsWith('.tmp')) continue;
        if (name == MemeProject.fileName) {
          project = entry;
        } else {
          await entry.copy('${to.path}/$name');
        }
      }
      // Written last and afresh: the copy is listed only once it is complete,
      // and sorts as the newest work.
      await _replace(
        await _file(copy, MemeProject.fileName),
        await project!.readAsBytes(),
      );
    } catch (_) {
      await to.delete(recursive: true);
      rethrow;
    }
    return copy;
  }
}

final projectStoreProvider = Provider<ProjectStore>(
  (ref) => FileProjectStore(getApplicationDocumentsDirectory),
);

final recentProjectsProvider = FutureProvider<List<ProjectSummary>>(
  (ref) => ref.watch(projectStoreProvider).list(),
);
