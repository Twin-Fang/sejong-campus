import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_size.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_svg.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/refetch_on_return.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../club/presentation/club_labels.dart' show didAgo;
import '../../../community/presentation/community_labels.dart' show attempt;
import '../../../game/presentation/widgets/game_parts.dart';
import '../../../me/presentation/widgets/detail_layout.dart' show currentOf;
import '../../../menu/domain/entities/app_feature.dart';
import '../../../quiz/presentation/quiz_labels.dart' show didOn;
import '../../ai_connect_providers.dart';
import '../../domain/entities/ai_connection.dart';
import '../widgets/ai_guide.dart';
import '../widgets/make_with_ai_row.dart' show aiConnectPath;

const _copyPath =
    'M8.5 8.5h10a1 1 0 0 1 1 1v9a1 1 0 0 1-1 1h-9a1 1 0 0 1-1-1ZM5.5 15.5a1 1 0 0 1-1-1v-9a1 1 0 0 1 1-1h9a1 1 0 0 1 1 1';
const _side = EdgeInsets.symmetric(horizontal: AppSpace.s20);

// 새 기능의 도구를 더하면 여기에 묶음을 하나 더한다
const _examples = [
  (
    feature: AppFeature.quiz,
    about: '초안을 만들고 내 퀴즈를 고쳐요',
    says: ['강의 자료로 객관식 10문제를 만들어 세종캠퍼스에 넣어 줘', '세종캠퍼스에 있는 내 퀴즈에 해설을 더해 줘'],
  ),
];

/// 쓰는 AI 앱을 연결하는 순서와 내가 연결한 AI. 연결하기 전에는 순서를, 연결한 뒤에는 목록을 먼저 보인다.
class AiConnectPage extends ConsumerStatefulWidget {
  const AiConnectPage({super.key});

  @override
  ConsumerState<AiConnectPage> createState() => _AiConnectPageState();
}

class _AiConnectPageState extends ConsumerState<AiConnectPage> {
  /// 연결한 뒤에 다른 AI를 더 연결하는 순서를 보고 있다.
  bool _isAdding = false;
  bool _busy = false;

  Future<void> _disconnect(AiConnection connection) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '${connection.name} 연결을 끊을까요?',
      message: '이 앱에서 더는 세종캠퍼스를 쓸 수 없어요. 만든 퀴즈는 그대로 남아요.',
      confirmLabel: '끊기',
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    final done = await attempt(context, () => ref.read(aiConnectionRepositoryProvider).disconnect(connection.id));
    if (!mounted) return;
    setState(() => _busy = false);
    // 다른 곳에서 이미 끊었을 수 있어 실패해도 다시 받는다
    ref.invalidate(aiConnectionsProvider);
    if (done) showNotice(context, '연결을 끊었어요');
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(aiConnectionsProvider), rows = currentOf(async);
    final isAdding = _isAdding && (rows?.isNotEmpty ?? false);
    return RefetchOnReturn(
      path: aiConnectPath,
      onReturn: () => ref.invalidate(aiConnectionsProvider),
      child: BackScaffold(
        title: isAdding ? '다른 AI 연결하기' : 'AI 연결',
        onBack: isAdding ? () => setState(() => _isAdding = false) : null,
        body: rows == null && async.hasError && !async.isLoading
            ? MessageView.error(
                async.error!,
                title: '연결한 AI를 불러오지 못했어요',
                onRetry: () => ref.invalidate(aiConnectionsProvider),
              )
            : ListView(
                key: ValueKey(isAdding),
                padding: const EdgeInsets.only(top: AppSpace.s8, bottom: AppSpace.s32),
                children: [
                  const Padding(padding: _side, child: GameHint('쓰던 AI에게 말하면 세종캠퍼스에 바로 넣어 줘요.')),
                  const SizedBox(height: AppSpace.s16),
                  if (rows == null)
                    const Padding(
                      padding: _side,
                      child: Column(children: [SkeletonRow(), SkeletonRow(), SkeletonRow()]),
                    )
                  else ...[
                    if (rows.isEmpty || isAdding) const AiGuide() else ..._connections(context, rows),
                    const RoomHeading('이렇게 말해 보세요'),
                    ..._sayings(context),
                  ],
                ],
              ),
      ),
    );
  }

  List<Widget> _connections(BuildContext context, List<AiConnection> rows) => [
    for (final row in rows) ...[
      _connection(context, row),
      const Divider(indent: AppSpace.s20, endIndent: AppSpace.s20),
    ],
    const SizedBox(height: AppSpace.s12),
    const Padding(padding: _side, child: GameHint('30일 동안 쓰지 않은 연결은 저절로 끊겨요.')),
    const SizedBox(height: AppSpace.s12),
    Padding(
      padding: _side,
      child: Align(
        alignment: Alignment.centerLeft,
        child: AppButton(
          label: '다른 AI 연결하기',
          neutral: true,
          compact: true,
          onPressed: () => setState(() => _isAdding = true),
        ),
      ),
    ),
  ];

  Widget _connection(BuildContext context, AiConnection row) {
    final textTheme = Theme.of(context).textTheme, used = row.lastUsedAt;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s12),
      child: Row(
        spacing: AppSpace.s12,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(row.name, style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold)),
                Text(isLocalHost(row.host) ? '컴퓨터에서 실행한 앱' : row.host, style: textTheme.bodyMedium),
                Text(
                  keepWords('${used == null ? '아직 쓴 적이 없어요' : didAgo(used, '썼어요')} · ${didOn(row.createdAt, '연결했어요')}'),
                  style: textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          MergeSemantics(
            child: Semantics(
              label: '${row.name} 연결',
              child: AppButton(
                label: '끊기',
                neutral: true,
                compact: true,
                onPressed: _busy ? null : () => _disconnect(row),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _sayings(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return [
      for (final (:feature, :about, :says) in _examples) ...[
        Padding(
          padding: _side,
          child: Row(
            spacing: AppSpace.s12,
            children: [
              AppSvg(feature.icon, height: AppSize.menuIcon),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(feature.label, style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold)),
                    Text(about, style: textTheme.bodyMedium),
                  ],
                ),
              ),
            ],
          ),
        ),
        for (final say in says)
          Padding(
            padding: const EdgeInsets.only(left: AppSpace.s20, right: AppSpace.s8, top: AppSpace.s8),
            child: Row(
              children: [
                Expanded(child: Text(keepWords(say), style: textTheme.bodyLarge)),
                IconButton(
                  tooltip: '‘$say’ 복사하기',
                  onPressed: () => copyText(context, say, '복사했어요. AI에게 붙여 넣어 보세요'),
                  icon: const LineIcon(_copyPath, size: 20),
                ),
              ],
            ),
          ),
      ],
    ];
  }
}
