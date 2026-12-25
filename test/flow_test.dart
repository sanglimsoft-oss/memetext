import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memetext/app.dart';
import 'package:memetext/data/project_store.dart';
import 'package:memetext_core/memetext_core.dart';

/// In memory, since file access does not complete under the test clock.
class MemoryStore implements ProjectStore {
  final works = <String, MemeProject>{};

  @override
  Future<List<ProjectSummary>> list() async => [
    for (final id in works.keys) ProjectSummary(id, DateTime(2026), null),
  ];

  @override
  Future<MemeProject> read(String id) async => works[id]!;

  @override
  Future<void> write(String id, MemeProject project) async =>
      works[id] = project;

  @override
  Future<void> writeThumbnail(String id, Uint8List png) async {}

  @override
  Future<String> addImage(String id, Uint8List bytes) async => 'image_1';

  @override
  Future<Uint8List> readImage(String id, String name) async => Uint8List(0);

  @override
  Future<void> prune(String id, MemeProject project) async {}

  @override
  Future<void> delete(String id) async => works.remove(id);

  @override
  Future<String> duplicate(String id) async {
    final copy = '${id}_copy';
    works[copy] = works[id]!;
    return copy;
  }
}

Future<void> pumpApp(
  WidgetTester tester,
  MemoryStore store,
  Locale locale, {
  Size size = const Size(360, 640),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.localesTestValue = [locale];
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [projectStoreProvider.overrideWithValue(store)],
      child: const App(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  for (final (locale, blank, preset, top, layout) in [
    (const Locale('en'), 'Blank layout', '4 grid', 'Top', 'Layout'),
    (const Locale('ko'), '빈 레이아웃 고르기', '4칸 격자', '위 문구', '레이아웃'),
  ]) {
    testWidgets('blank layout, long caption, 360x640 ($locale)', (
      tester,
    ) async {
      final store = MemoryStore();
      await pumpApp(tester, store, locale);

      await tester.tap(find.text(blank));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text(preset),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text(preset));
      await tester.pumpAndSettle();
      expect(store.works.values.single.panels, hasLength(4));

      await tester.tap(find.text(top));
      await tester.pumpAndSettle();
      final long = '아주 긴 문구 supercalifragilistic 😀 ' * 8;
      await tester.enterText(find.byType(TextField), long);
      await tester.pumpAndSettle();
      expect(store.works.values.single.captions.single.text, long);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text(layout));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('saved work opens again and can be edited, undo restores', (
    tester,
  ) async {
    final store = MemoryStore();
    store.works['1'] = MemeProject(
      topBand: 0.2,
      captions: [Caption(id: 'a', text: 'before', y: 0.1)],
    );
    await pumpApp(tester, store, const Locale('en'));

    await tester.tap(find.bySemanticsLabel('Open work 1'));
    await tester.pumpAndSettle();
    final canvas = tester.getRect(find.byKey(const Key('canvas')));
    await tester.tapAt(
      Offset(canvas.center.dx, canvas.top + canvas.height * 0.1),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'after');
    await tester.pumpAndSettle();
    expect(store.works['1']!.caption('a')!.text, 'after');

    await tester.tap(find.byTooltip('Undo'));
    await tester.pumpAndSettle();
    expect(store.works['1']!.caption('a')!.text, 'before');
  });

  testWidgets('delete a recent work', (tester) async {
    final store = MemoryStore()..works['1'] = MemeProject();
    await pumpApp(tester, store, const Locale('en'));

    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(store.works, isEmpty);
  });

  testWidgets('landscape editor has no overflow', (tester) async {
    final store = MemoryStore()..works['1'] = MemeProject();
    await pumpApp(
      tester,
      store,
      const Locale('ko'),
      size: const Size(640, 360),
    );

    await tester.scrollUntilVisible(
      find.byTooltip('삭제'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.bySemanticsLabel('1번 작업 열기'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
