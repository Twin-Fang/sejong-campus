import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../community/presentation/community_labels.dart' show attempt;
import '../../domain/entities/emoticon.dart';
import '../../emoticon_providers.dart';
import '../providers/emoticon_data_providers.dart';
import '../widgets/emoticon_image.dart';

/// 채팅에서 쓰는 묶음. 기본 묶음은 늘 앞에 있고, 받은 묶음은 순서를 바꾸거나 뺀다.
class MyEmoticonsPage extends ConsumerStatefulWidget {
  const MyEmoticonsPage({super.key});

  @override
  ConsumerState<MyEmoticonsPage> createState() => _MyEmoticonsPageState();
}

class _MyEmoticonsPageState extends ConsumerState<MyEmoticonsPage> {
  bool _isBusy = false;

  Future<bool> _run(Future<void> Function() action) async {
    setState(() => _isBusy = true);
    final done = await attempt(context, action);
    if (!mounted) return false;
    if (done) refreshReceived(ref);
    setState(() => _isBusy = false);
    return done;
  }

  Future<void> _move(List<EmoticonPack> received, int from, int to) {
    final ids = [for (final pack in received) pack.id];
    ids.insert(to, ids.removeAt(from));
    return _run(() => ref.read(emoticonRepositoryProvider).reorder(ids));
  }

  Future<void> _remove(EmoticonPack pack) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '${pack.name} 이모티콘을 뺄까요?',
      message: pack.isReceivable
          ? '이미 보낸 이모티콘은 그대로 보여요. 언제든 다시 받을 수 있어요.'
          : '내려간 이모티콘이라 빼면 다시 받을 수 없어요. 이미 보낸 이모티콘은 그대로 보여요.',
      confirmLabel: '빼기',
    );
    if (!confirmed || !mounted) return;
    if (await _run(() => ref.read(emoticonRepositoryProvider).remove(pack.id)) && mounted) {
      showNotice(context, '이모티콘을 뺐어요');
    }
  }

  @override
  Widget build(BuildContext context) => BackScaffold(
    title: '내 이모티콘',
    body: switch (ref.watch(usableEmoticonsProvider)) {
      AsyncValue(value: final packs?) => _content(packs),
      AsyncValue(isLoading: true) => const SkeletonList(row: SkeletonRow(leading: 64)),
      AsyncValue(:final error?) => MessageView.error(error, onRetry: () => ref.invalidate(usableEmoticonsProvider)),
      _ => const SizedBox.shrink(),
    },
  );

  Widget _content(List<EmoticonPack> packs) {
    final received = [...packs.where((it) => !it.isDefault)];
    return ListView(
      padding: const EdgeInsets.all(AppSpace.s20),
      children: [
        Text('채팅에서 이 순서대로 보여요.', style: Theme.of(context).textTheme.bodyMedium),
        Align(
          alignment: Alignment.centerLeft,
          child: AppLinkButton(
            label: '내가 만든 이모티콘',
            arrow: true,
            onPressed: () => context.push('/emoticons/applications'),
          ),
        ),
        for (final pack in packs.where((it) => it.isDefault)) EmoticonPackRow(pack: pack, detail: '기본 이모티콘'),
        for (final (index, pack) in received.indexed)
          EmoticonPackRow(
            pack: pack,
            detail: pack.maker,
            actions: [
              AppLinkButton(
                label: '위로',
                onPressed: _isBusy || index == 0 ? null : () => _move(received, index, index - 1),
              ),
              AppLinkButton(
                label: '아래로',
                onPressed: _isBusy || index == received.length - 1 ? null : () => _move(received, index, index + 1),
              ),
              AppLinkButton(label: '빼기', onPressed: _isBusy ? null : () => _remove(pack)),
            ],
          ),
        if (received.isEmpty) ...[
          const SizedBox(height: AppSpace.s24),
          Text(
            keepWords('마음에 드는 이모티콘을 받아 보세요.'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpace.s12),
          AppButton(label: '이모티콘 받기', onPressed: () => context.push('/emoticons')),
        ],
      ],
    );
  }
}

/// 내 이모티콘의 한 줄. 누르면 묶음이 열린다.
class EmoticonPackRow extends StatelessWidget {
  const EmoticonPackRow({super.key, required this.pack, required this.detail, this.actions = const []});

  final EmoticonPack pack;
  final String detail;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MergeSemantics(
          child: Semantics(
            button: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => context.push('/emoticons/${pack.id}'),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
                child: Row(
                  spacing: AppSpace.s14,
                  children: [
                    EmoticonCover(pack.emoticons.firstOrNull?.url, size: 64),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(keepWords(pack.name), style: textTheme.titleMedium?.copyWith(fontWeight: AppFont.bold)),
                          Text(keepWords(detail), style: textTheme.bodyMedium),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (actions.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 64 + AppSpace.s14),
            child: Wrap(spacing: AppSpace.s20, children: actions),
          ),
        const Divider(),
      ],
    );
  }
}
