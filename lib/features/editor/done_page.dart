import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n.dart';
import '../../data/media.dart';

/// Shows the finished picture. Pops true when the user wants to go home.
class DonePage extends ConsumerWidget {
  const DonePage({
    super.key,
    required this.png,
    required this.name,
    required this.saved,
  });

  final Uint8List png;
  final String name;
  final bool saved;

  Future<void> _share(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final failed = context.tr('Could not share.', '공유하지 못했습니다.');
    final box = context.findRenderObject()! as RenderBox;
    try {
      await ref
          .read(mediaProvider)
          .share(png, name, box.localToGlobal(Offset.zero) & box.size);
    } on Exception {
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          saved
              ? context.tr('Saved', '저장 완료')
              : context.tr('Not saved', '저장 안 됨'),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: Image.memory(png, fit: BoxFit.contain)),
              const SizedBox(height: 12),
              Text(
                saved
                    ? context.tr('Saved to your photos.', '사진 보관함에 저장했습니다.')
                    : context.tr(
                        'Photo access was refused or saving failed. You can '
                            'still share the picture, or allow access in '
                            'system settings.',
                        '사진 접근이 거부되었거나 저장에 실패했습니다. 공유는 할 수 있고, '
                            '시스템 설정에서 접근을 허용할 수도 있습니다.',
                      ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Builder(
                builder: (context) => FilledButton.icon(
                  onPressed: () => _share(context, ref),
                  icon: const Icon(Icons.share),
                  label: Text(context.tr('Share', '공유')),
                ),
              ),
              Wrap(
                alignment: WrapAlignment.center,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: Text(context.tr('Keep editing', '계속 편집')),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    child: Text(context.tr('Home', '홈으로')),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
