import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:memetext/data/project_store.dart';
import 'package:memetext_core/memetext_core.dart';

void main() {
  late Directory root;
  setUp(() async => root = await Directory.systemTemp.createTemp('memetext'));
  tearDown(() => root.delete(recursive: true));

  FileProjectStore open() => FileProjectStore(() async => root);

  test('a work and its picture survive a restart', () async {
    final first = open();
    final image = await first.addImage('1', Uint8List.fromList([1, 2, 3]));
    final project = MemeProject(
      panels: [Panel(image: image)],
      captions: [Caption(id: 'a', text: '안녕 😀')],
    );
    await first.write('1', project);

    final second = open();
    expect((await second.list()).single.id, '1');
    expect(await second.read('1'), project);
    expect(await second.readImage('1', image), [1, 2, 3]);
  });

  test('a duplicate has its own copy of the work and pictures', () async {
    final store = open();
    final image = await store.addImage('1', Uint8List.fromList([1, 2, 3]));
    final project = MemeProject(panels: [Panel(image: image)]);
    await store.write('1', project);

    final copy = await store.duplicate('1');
    await store.delete('1');

    expect((await store.list()).single.id, copy);
    expect(await store.read(copy), project);
    expect(await store.readImage(copy, image), [1, 2, 3]);
  });

  test('damaged data is reported as an exception, not a crash', () async {
    final file = File('${root.path}/projects/1/meme.json');
    await file.create(recursive: true);
    for (final text in ['', '{"version":1,"panels":[]}', '[1]']) {
      await file.writeAsString(text);
      await expectLater(open().read('1'), throwsFormatException);
    }
    expect((await open().list()).single.id, '1');
  });
}
