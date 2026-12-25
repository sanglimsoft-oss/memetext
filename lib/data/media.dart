import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gal/gal.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Longest side of an imported or exported picture.
const maxImageSide = 4096;

/// The system picker, photo library and share sheet.
class Media {
  const Media();

  /// The chosen picture, or null when the user cancels.
  Future<Uint8List?> pickImage() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: maxImageSide.toDouble(),
      maxHeight: maxImageSide.toDouble(),
      requestFullMetadata: false,
    );
    return file?.readAsBytes();
  }

  /// False when the photo library refused the picture.
  Future<bool> saveToGallery(Uint8List png, String name) async {
    try {
      if (!await Gal.hasPermission() && !await Gal.requestPermission()) {
        return false;
      }
      await Gal.putImageBytes(png, name: name);
      return true;
    } on GalException {
      return false;
    }
  }

  Future<void> share(Uint8List png, String name, Rect origin) async {
    final file = File('${(await getTemporaryDirectory()).path}/$name.png');
    await file.writeAsBytes(png);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'image/png')],
        sharePositionOrigin: origin,
      ),
    );
  }
}

final mediaProvider = Provider<Media>((ref) => const Media());
