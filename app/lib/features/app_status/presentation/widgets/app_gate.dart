import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../auth/domain/entities/avatar.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../domain/entities/app_status.dart';
import '../providers/app_block_provider.dart';

/// 점검 중이거나 업데이트해야 하면 앱을 덮는다. 켤 때와 앱으로 돌아올 때 확인하고, 확인하지 못하면 막지 않는다.
class AppGate extends ConsumerStatefulWidget {
  const AppGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AppGate> createState() => _AppGateState();
}

class _AppGateState extends ConsumerState<AppGate> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => ref.invalidate(appBlockProvider));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(appBlockProvider);
    final block = async.value;
    // 보던 화면은 아래에 그대로 둬서, 점검이 끝나면 이어서 쓴다
    return Stack(
      children: [
        ExcludeFocus(excluding: block != null, child: widget.child),
        if (block != null)
          Positioned.fill(
            child: BlockSemantics(
              child: _BlockScreen(
                block: block,
                checking: async.isLoading,
                onCheck: () => ref.invalidate(appBlockProvider),
              ),
            ),
          ),
      ],
    );
  }
}

class _BlockScreen extends StatelessWidget {
  const _BlockScreen({required this.block, required this.checking, required this.onCheck});

  final AppBlock block;
  final bool checking;
  final VoidCallback onCheck;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final muted = textTheme.bodyLarge?.copyWith(color: context.colors.fgMuted, fontWeight: FontWeight.w400);
    final (title, message, note) = switch (block) {
      MaintenanceBlock(:final maintenance) => ('지금은 점검하고 있어요', maintenance.message, _endText(maintenance)),
      UpdateBlock(:final message, :final storeUrl) => (
        '업데이트가 필요해요',
        message,
        storeUrl == null ? '스토어에서 세종캠퍼스를 찾아 업데이트해 주세요.' : null,
      ),
    };
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        const AvatarImage(Avatar.gate, size: 64),
                        const SizedBox(height: 28),
                        Semantics(
                          header: true,
                          child: Text(title, textAlign: TextAlign.center, style: textTheme.headlineMedium),
                        ),
                        const SizedBox(height: 12),
                        Text(message, textAlign: TextAlign.center, style: muted),
                        if (note != null) ...[
                          const SizedBox(height: 12),
                          Text(note, textAlign: TextAlign.center, style: textTheme.bodyLarge),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              switch (block) {
                UpdateBlock(:final storeUrl?) => AppButton(
                  label: '업데이트하기',
                  onPressed: () => _openStore(context, storeUrl),
                ),
                _ => AppButton(label: '다시 확인하기', onPressed: checking ? null : onCheck),
              },
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openStore(BuildContext context, String storeUrl) async {
    if (await openOutsideApp(storeUrl) || !context.mounted) return;
    showErrorNotice(context, '스토어를 열지 못했어요. 스토어에서 세종캠퍼스를 찾아 주세요.');
  }

  // 기기의 시간대와 상관없이 한국 시각으로 적는다
  String? _endText(Maintenance maintenance) {
    final end = maintenance.endsAt?.toUtc().add(const Duration(hours: 9));
    if (end == null) return null;
    final minute = end.minute == 0 ? '' : ' ${end.minute}분';
    return '${end.month}월 ${end.day}일 ${end.hour}시$minute에 끝날 예정이에요';
  }
}
