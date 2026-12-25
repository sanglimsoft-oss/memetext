# Meme Text Editor

Open-source app by SanglimSoft for iOS and Android. 한국어 이름: 밈 문구 편집기

Put captions on your own photos and save them. No watermark, no account, no ads,
no network: everything stays on the device.

| Works | Captions | Layout |
|---|---|---|
| <img src="docs/home.png" width="240" alt="Recent memes and blank layouts"> | <img src="docs/editor.png" width="240" alt="Picture with top and bottom captions"> | <img src="docs/layout.png" width="240" alt="Panel layouts and margin bands"> |

- Pick a photo and crop it (original, 1:1, 4:5, 16:9) by dragging and pinching
- Top, bottom and free-position captions with five fonts, size, color and outline
- White (or colored) margin bands
- Split layouts of two to four panels
- Save to the photo library or share; recent works stay editable
- Duplicate a saved work to reuse its layout
- English and Korean, light and dark

Fonts in `assets/fonts/` (Anton, Black Han Sans, Do Hyeon, Nanum Gothic) are
under the SIL Open Font License; the license texts are next to them.

- `lib/` — the Flutter app
- `packages/memetext_core/` — the logic, in pure Dart

## Build

```sh
flutter pub get
flutter run
```

## License

Apache-2.0. The SanglimSoft name, the app name and the icons are not included; see `NOTICE`.
