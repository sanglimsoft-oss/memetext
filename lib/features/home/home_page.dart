import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:memetext_core/memetext_core.dart';
import 'package:sanglimsoft_design/sanglimsoft_design.dart';

import '../../core/app_info.dart';
import '../../core/l10n.dart';
import '../../data/media.dart';
import '../../data/project_store.dart';
import '../editor/editor_page.dart';
import '../editor/painter.dart';
import '../editor/tools.dart';
import '../settings/settings_page.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  var _busy = false;

  ProjectStore get _store => ref.read(projectStoreProvider);

  Future<void> _open(String id) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => EditorPage(id)));
    if (mounted) ref.invalidate(recentProjectsProvider);
  }

  /// Runs [create] and opens the work it returns, if any.
  Future<void> _create(Future<String?> Function() create) async {
    if (_busy) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final failed = context.tr(
      'Could not start a new work.',
      '새 작업을 만들지 못했습니다.',
    );
    String? id;
    try {
      id = await create();
    } on Exception {
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (id != null) await _open(id);
  }

  Future<String?> _fromPhoto() async {
    final bytes = await ref.read(mediaProvider).pickImage();
    if (bytes == null) return null;
    // Rejects unreadable files before anything is written.
    (await decodeImage(bytes)).dispose();
    final id = newId();
    final name = await _store.addImage(id, bytes);
    await _store.write(id, MemeProject(panels: [Panel(image: name)]));
    return id;
  }

  Future<void> _blank() async {
    final project = await showModalBottomSheet<MemeProject>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              leading: const Icon(Icons.crop_7_5),
              title: Text(context.tr('White band on top', '위쪽 흰 띠')),
              onTap: () => Navigator.pop(context, MemeProject(topBand: 0.25)),
            ),
            ListTile(
              leading: const Icon(Icons.view_agenda_outlined),
              title: Text(
                context.tr('White bands, top and bottom', '위·아래 흰 띠'),
              ),
              onTap: () => Navigator.pop(
                context,
                MemeProject(topBand: 0.2, bottomBand: 0.2),
              ),
            ),
            for (final preset in splitPresets.skip(1))
              ListTile(
                leading: const Icon(Icons.grid_view),
                title: Text(context.tr(preset.en, preset.ko)),
                onTap: () => Navigator.pop(
                  context,
                  MemeProject(
                    aspect: CanvasAspect.square,
                    panels: [for (var i = 0; i < preset.count; i++) Panel()],
                    layout: preset.layout,
                    gap: 0.015,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    if (project == null || !mounted) return;
    await _create(() async {
      final id = newId();
      await _store.write(id, project);
      return id;
    });
  }

  Future<void> _delete(String id) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('Delete this work?', '이 작업을 삭제할까요?')),
        content: Text(
          context.tr(
            'Pictures already saved to your photos are kept.',
            '사진 보관함에 저장한 이미지는 남습니다.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('Cancel', '취소')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('Delete', '삭제')),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final failed = context.tr('Could not delete.', '삭제하지 못했습니다.');
    try {
      await _store.delete(id);
    } on Exception {
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    }
    if (mounted) ref.invalidate(recentProjectsProvider);
  }

  Future<void> _duplicate(String id) async {
    final messenger = ScaffoldMessenger.of(context);
    final failed = context.tr('Could not duplicate.', '복제하지 못했습니다.');
    try {
      await _store.duplicate(id);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    }
    if (mounted) ref.invalidate(recentProjectsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final recent = ref.watch(recentProjectsProvider);
    // A phone on its side has little height: keep recent works in view.
    final short = MediaQuery.sizeOf(context).height < 500;
    final blank = _busy ? null : _blank;
    final blankLabel = context.tr('Blank layout', '빈 레이아웃 고르기');
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr(AppInfo.nameEn, AppInfo.nameKo)),
        actions: [
          IconButton(
            tooltip: context.tr('Settings', '설정'),
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
            ),
          ),
        ],
      ),
      bottomNavigationBar: ActionDock(
        action: ActionDot(
          icon: Icons.add_photo_alternate_outlined,
          tooltip: context.tr('New from a photo', '사진으로 새로 만들기'),
          onPressed: () => _create(_fromPhoto),
        ),
        title: context.tr('Pick a photo', '사진 고르기'),
        onTap: () => _create(_fromPhoto),
        trailing: (recent.value?.isEmpty ?? true)
            ? null
            : IconButton(
                tooltip: context.tr('Continue last work', '마지막 작업 이어 하기'),
                icon: const Icon(Icons.history),
                onPressed: () => _open(recent.value!.first.id),
              ),
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                16,
                short ? SlGap.s : 16,
                16,
                short ? SlGap.s : 16,
              ),
              sliver: SliverList.list(
                children: [
                  if (_busy) const LinearProgressIndicator(),
                  if (short)
                    OutlinedButton.icon(
                      icon: const Icon(Icons.grid_view),
                      label: Text(blankLabel),
                      onPressed: blank,
                    )
                  else
                    SizedBox(
                      height: 60 + MediaQuery.textScalerOf(context).scale(28),
                      child: SlTile(
                        icon: Icons.grid_view,
                        label: blankLabel,
                        onTap: blank,
                      ),
                    ),
                  SizedBox(height: short ? SlGap.s : SlGap.l),
                  Text(
                    context.tr('Recent', '최근 작업'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (recent.hasError)
                    Text(
                      context.tr(
                        'Could not read saved works.',
                        '저장한 작업을 읽지 못했습니다.',
                      ),
                    )
                  else if (recent.value?.isEmpty ?? false)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        context.tr(
                          'Works you edit appear here.',
                          '편집한 작업이 여기에 보입니다.',
                        ),
                      ),
                    ),
                ],
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              sliver: SliverGrid.builder(
                gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: short ? 130 : 180,
                  // Room for the buttons under the picture, not on it.
                  childAspectRatio: 0.8,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                ),
                itemCount: recent.value?.length ?? 0,
                itemBuilder: (context, i) {
                  final work = recent.value![i];
                  final thumbnail = work.thumbnail;
                  return Material(
                    color: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest,
                    borderRadius: slCorners,
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (thumbnail == null)
                                const Icon(Icons.image_outlined, size: 40)
                              else
                                Image.memory(
                                  thumbnail,
                                  fit: BoxFit.contain,
                                  gaplessPlayback: true,
                                  errorBuilder: (_, _, _) => const Icon(
                                    Icons.image_outlined,
                                    size: 40,
                                  ),
                                ),
                              InkWell(
                                onTap: () => _open(work.id),
                                child: Semantics(
                                  label: context.tr(
                                    'Open work ${i + 1}',
                                    '${i + 1}번 작업 열기',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: context.tr('Duplicate', '복제'),
                              icon: const Icon(Icons.copy_outlined, size: 18),
                              onPressed: () => _duplicate(work.id),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: context.tr('Delete', '삭제'),
                              icon: const Icon(Icons.delete_outline, size: 18),
                              onPressed: () => _delete(work.id),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
