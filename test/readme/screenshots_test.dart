// Walks through the main screens with made-up data. To save them for the README:
// SHOTS=1 flutter test test/readme
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memetext/app.dart';
import 'package:memetext/data/project_store.dart';
import 'package:memetext/features/editor/painter.dart';
import 'package:memetext_core/memetext_core.dart';

import 'shot.dart';

class _Store implements ProjectStore {
  _Store(this.works, this.images, this.thumbnails);

  final Map<String, MemeProject> works;
  final Map<String, Uint8List> images;
  final Map<String, Uint8List> thumbnails;

  @override
  Future<List<ProjectSummary>> list() async => [
    for (final id in works.keys)
      ProjectSummary(id, DateTime(2026, 12, 19), thumbnails[id]),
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
  Future<Uint8List> readImage(String id, String name) async => images[name]!;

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

/// A drawn landscape standing in for the user's photo.
Future<Uint8List> _scene(Color sky, Color sun, Color far, Color near) async {
  const w = 800.0, h = 800.0;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawRect(const Rect.fromLTWH(0, 0, w, h), Paint()..color = sky);
  canvas.drawCircle(const Offset(580, 250), 90, Paint()..color = sun);
  canvas.drawPath(
    Path()
      ..moveTo(0, 520)
      ..quadraticBezierTo(220, 320, 460, 500)
      ..quadraticBezierTo(640, 380, w, 470)
      ..lineTo(w, h)
      ..lineTo(0, h),
    Paint()..color = far,
  );
  canvas.drawPath(
    Path()
      ..moveTo(0, 640)
      ..quadraticBezierTo(380, 500, w, 660)
      ..lineTo(w, h)
      ..lineTo(0, h),
    Paint()..color = near,
  );
  final image = await recorder.endRecording().toImage(w.toInt(), h.toInt());
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return png!.buffer.asUint8List();
}

Caption _caption(String id, String text, double y) => Caption(
  id: id,
  text: text,
  y: y,
  fontFamily: 'Anton',
  fontSize: 0.09,
  uppercase: true,
);

MemeProject _meme(String image, String top, String bottom) => MemeProject(
  aspect: CanvasAspect.square,
  panels: [Panel(image: image)],
  captions: [_caption('c1', top, 0.13), _caption('c2', bottom, 0.87)],
);

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(() async {
    await loadShotFonts();
    await loadCaptionFonts();
  });

  testWidgets('screenshots', (tester) async {
    usePhone(tester);
    final works = {
      '1': _meme('dawn', 'Me on Monday', 'Before coffee'),
      '2': _meme('night', 'One more episode', 'At 3 a.m.'),
      '3': _meme('noon', 'The weekend', 'Where did it go'),
    };
    final images = <String, Uint8List>{};
    final thumbnails = <String, Uint8List>{};
    await tester.runAsync(() async {
      images['dawn'] = await _scene(
        const Color(0xFFF2B880),
        const Color(0xFFFFF1C1),
        const Color(0xFF8C5E7A),
        const Color(0xFF3F3B5C),
      );
      images['night'] = await _scene(
        const Color(0xFF1F2A4D),
        const Color(0xFFE8ECF5),
        const Color(0xFF34497A),
        const Color(0xFF15203A),
      );
      images['noon'] = await _scene(
        const Color(0xFF8CCBE8),
        const Color(0xFFFFE08A),
        const Color(0xFF6FA86B),
        const Color(0xFF3E7350),
      );
      for (final MapEntry(:key, :value) in works.entries) {
        final name = value.panels.single.image;
        final image = await decodeImage(images[name]!);
        thumbnails[key] = await renderPng(value, {name: image}, maxSide: 360);
        image.dispose();
      }
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          projectStoreProvider.overrideWithValue(
            _Store(works, images, thumbnails),
          ),
        ],
        child: const App(),
      ),
    );
    await _settle(tester);
    await saveShot(tester, 'home');

    await tester.tap(find.bySemanticsLabel('Open work 1'));
    await _settle(tester);
    await saveShot(tester, 'editor');

    await tester.tap(find.widgetWithText(ChoiceChip, 'Layout'));
    await _settle(tester);
    await saveShot(tester, 'layout');
  });
}
