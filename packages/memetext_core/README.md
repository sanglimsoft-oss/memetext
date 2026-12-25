# memetext_core

Core logic of the SanglimSoft Meme Text Editor app, in pure Dart with no dependencies.

- Canvas shapes 1:1, 4:5, 16:9 or the original, with margin bands above and below
- Two to four split panels and undistorted "cover" cropping with focus and zoom
- Automatic font sizing and line wrapping, including long words written without spaces
- Captions with outline, alignment and uppercase, placed as fractions of the image
- Editing commands with undo and redo, and a versioned `meme.json` format

```dart
import 'package:memetext_core/memetext_core.dart';

void main() {
  final editor = MemeEditor()
    ..execute(const SetAspect(CanvasAspect.square))
    ..execute(AddCaption(Caption(id: 'top', text: 'so wow', y: 0.1)));

  final layout = layoutMeme(editor.project, PixelSize(1920, 1080));
  final fitted = fitCaption(
    editor.project.captions.single,
    layout.size,
    // Replace with a real measurement from your text engine.
    (line, size) => line.length * size * 0.6,
  );
  print('${fitted.fontSize} ${fitted.lines}');
}
```

## Limits

- The package computes geometry and text layout; decoding, drawing and saving pictures are up to the app.
- Text width comes from the function you pass in, so results are only as accurate as that function.
- Wrapping breaks at spaces, or between characters in words of more than eight characters (shorter ones only when the text would not fit otherwise). It does not apply language-specific line-breaking or hyphenation rules, and it does not handle every complex script.
- Undo history lives in memory and is not saved.

## License

Apache-2.0. The SanglimSoft name, app names and icons are not included; see `NOTICE`.
