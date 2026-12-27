import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../app_status/domain/entities/app_status.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../settings/settings_providers.dart';
import '../../domain/entities/admin.dart';
import '../providers/admin_providers.dart';
import '../widgets/admin_parts.dart';

const _title = '앱 최소 버전';
const _ringSize = 26.0;

/// 앱 최소 버전과 업데이트 안내 글. 두 휴대폰을 따로 바꾼다.
class AdminVersionsPage extends ConsumerWidget {
  const AdminVersionsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => AdminLoader(
    title: _title,
    value: ref.watch(adminSettingsProvider),
    onRetry: () => ref.invalidate(adminSettingsProvider),
    builder: (settings) => AdminScaffold(
      title: _title,
      children: [
        const AdminNote('이보다 낮은 앱은 업데이트해야 쓸 수 있어요.'),
        for (final platform in AppPlatform.values) ...[
          if (platform != AppPlatform.values.first) const SectionGap(),
          AdminHeading(platform.label),
          AppRow(
            label: '최소 버전',
            value: settings[platform.versionKey],
            onTap: () => context.push('/admin/versions/${platform.code}'),
          ),
          AppRow(
            label: '업데이트 안내 글',
            description: settings[platform.messageKey],
            onTap: () => context.push('/admin/versions/${platform.code}/message'),
          ),
          const SizedBox(height: AppSpace.s8),
        ],
      ],
    ),
  );
}

/// 한 휴대폰의 최소 버전을 바꾼다. 올리면 낮은 앱이 모두 막히므로, 스토어에 나온 버전인지 직접 누르게 한다.
class AdminVersionPage extends ConsumerStatefulWidget {
  const AdminVersionPage({super.key, required this.platform});

  final AppPlatform platform;

  @override
  ConsumerState<AdminVersionPage> createState() => _AdminVersionPageState();
}

class _AdminVersionPageState extends ConsumerState<AdminVersionPage> with AdminAction {
  final _version = TextEditingController();
  bool _isInStore = false;

  @override
  void dispose() {
    _version.dispose();
    super.dispose();
  }

  Future<void> _openStore() async {
    String? url;
    if (!await run(() async => url = await ref.read(adminRepositoryProvider).getStoreUrl(widget.platform))) return;
    if (url != null && await openOutsideApp(url!)) return;
    if (mounted) showErrorNotice(context, '스토어를 열지 못했어요. ${widget.platform.store}에서 세종캠퍼스를 찾아 주세요.');
  }

  Future<void> _save(String current, {required bool isRaising}) async {
    final next = _version.text.trim(), label = widget.platform.label;
    final confirmed = await showConfirmDialog(
      context,
      title: '$label 최소 버전을 ${isRaising ? '올릴까요' : '낮출까요'}?',
      message:
          '$current → $next\n\n'
          '${isRaising ? '$next보다 낮은 앱을 쓰는 학생은 업데이트할 때까지 앱을 쓸 수 없어요.' : '막혀 있던 학생이 다시 앱을 쓸 수 있어요.'}',
      confirmLabel: isRaising ? '올리기' : '낮추기',
    );
    if (!confirmed || !mounted) return;
    final container = ProviderScope.containerOf(context);
    final saved = await run(() => ref.read(adminRepositoryProvider).saveSettings({widget.platform.versionKey: next}));
    refreshAdminSettings(container);
    if (!saved || !mounted) return;
    showNotice(context, '$label 최소 버전을 바꿨어요');
    context.pop();
  }

  @override
  Widget build(BuildContext context) => AdminLoader(
    title: '${widget.platform.label} 최소 버전',
    value: ref.watch(adminSettingsProvider),
    onRetry: () => ref.invalidate(adminSettingsProvider),
    builder: _page,
  );

  Widget _page(AdminSettings settings) {
    final AppPlatform(:label, :store, :versionKey) = widget.platform;
    final current = settings[versionKey], next = _version.text.trim();
    final isValid = RegExp(r'^\d{1,4}\.\d{1,4}\.\d{1,4}$').hasMatch(next);
    final isRaising = isValid && isOlderVersion(current, next), isLowering = isValid && isOlderVersion(next, current);
    final isMine = (defaultTargetPlatform == TargetPlatform.iOS) == (widget.platform == AppPlatform.ios);
    final mine = isMine ? ref.watch(appVersionProvider).value : null;
    return AdminScaffold(
      title: '$label 최소 버전',
      footer: [
        if (next.isNotEmpty && !isValid) const EffectNote('0.70.0처럼 숫자 세 개를 점으로 이어 주세요.'),
        if (isRaising) ...[
          EffectNote('스토어에 없는 버전이면 학생이 업데이트할 수 없어요.', lead: '$next보다 낮은 $label 앱은 모두 막혀요.'),
          if (mine != null && isOlderVersion(mine, next)) const EffectNote('내 휴대폰의 앱보다 높은 버전이에요. 숫자를 다시 봐 주세요.'),
          _StoreCheck(
            label: '$store에 나온 버전이에요',
            isChecked: _isInStore,
            onChanged: () => setState(() => _isInStore = !_isInStore),
          ),
          AppLinkButton(label: '$store에서 확인하러 가기', arrow: true, onPressed: isBusy ? null : _openStore),
        ],
        if (isLowering) EffectNote('$next 이상인 앱을 쓰는 학생은 다시 들어올 수 있어요.', isSafe: true),
        AppButton(
          label: isLowering ? '최소 버전 낮추기' : '최소 버전 올리기',
          onPressed: isBusy || !(isLowering || isRaising && _isInStore)
              ? null
              : () => _save(current, isRaising: isRaising),
        ),
      ],
      children: [
        AdminFacts([
          (label: '지금 최소 버전', value: current, note: ''),
          if (mine != null) (label: '내 휴대폰의 앱', value: mine, note: ''),
        ]),
        Padding(
          padding: const EdgeInsets.all(AppSpace.s20),
          child: AppTextField(
            label: '바꿀 버전',
            hint: '예: 0.70.0',
            controller: _version,
            keyboardType: TextInputType.datetime,
            maxLength: 14,
            // 확인한 것은 그 숫자에만 맞다
            onChanged: (_) => setState(() => _isInStore = false),
          ),
        ),
      ],
    );
  }
}

class _StoreCheck extends StatelessWidget {
  const _StoreCheck({required this.label, required this.isChecked, required this.onChanged});

  final String label;
  final bool isChecked;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MergeSemantics(
      child: Semantics(
        checked: isChecked,
        child: InkWell(
          onTap: onChanged,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(
              spacing: AppSpace.s12,
              children: [
                Container(
                  width: _ringSize,
                  height: _ringSize,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isChecked ? colors.fgBrand : null,
                    border: isChecked ? null : Border.all(color: colors.fgSubtle, width: 1.5),
                  ),
                  child: isChecked ? const LineIcon(checkPath, size: 16, color: AppColors.onSolid) : null,
                ),
                Expanded(
                  child: Text(label, style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
