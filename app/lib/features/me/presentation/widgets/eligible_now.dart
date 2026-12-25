import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../auth/domain/entities/me.dart';
import '../../../auth/domain/entities/profile.dart';
import '../../../notice/presentation/widgets/category_icon.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../domain/entities/eligible.dart';
import 'detail_layout.dart';

const _gradePath = 'M3.5 9.5 12 5.5l8.5 4L12 13.5zM7 11.5v4c1.4 1.2 3 1.8 5 1.8s3.6-.6 5-1.8v-4';
const _searchPath = 'M11 4a7 7 0 1 0 0 14 7 7 0 0 0 0-14zM16 16l4 4';
const _arrowPath = 'M5 12h14M13 6l6 6-6 6';
const _tips = {ProfileField.gpa: '평점을', ProfileField.language: '어학 점수를', ProfileField.secondMajor: '복수전공·부전공을'};
const _slotNames = {ProfileField.gpa: '평점', ProfileField.language: '어학 점수', ProfileField.secondMajor: '복수·부전공'};

/// 맨 위: 지금 지원할 수 있는 공지의 수, 그 근거인 내 조건, 그 공지들.
class EligibleNow extends StatelessWidget {
  const EligibleNow({super.key, required this.me, required this.async, required this.onEdit, required this.onRetry});

  final Me me;
  final AsyncValue<Eligible?> async;
  final ValueChanged<ProfileField> onEdit;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;
    final found = currentOf(async);
    final failed = found == null && async.hasError && !async.isLoading;
    final blank = ProfileField.values.where((field) => me.profile[field] == null).firstOrNull;
    final more = blank == null ? 0 : found?.unlocks[blank] ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s6,
            children: [
              Text([me.name, ?me.major].join(' · '), style: textTheme.bodyMedium),
              Semantics(liveRegion: true, child: _headline(context, found, failed)),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s20),
        _slots(context, blank),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, AppSpace.s20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (blank != null) MutedText(more > 0 ? '${_tips[blank]} 넣으면 $more건을 더 확인해 드려요.' : blank.why),
              const SizedBox(height: AppSpace.s8),
              if (found != null)
                _Notices(found)
              else if (failed) ...[
                Text(errorMessageOf(async.error!), style: textTheme.bodyMedium?.copyWith(color: colors.fgBrand)),
                const SizedBox(height: AppSpace.s12),
                AppButton(label: '다시 시도하기', neutral: true, onPressed: onRetry),
              ] else
                for (var i = 0; i < 3; i++)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpace.s12),
                    child: Skeleton(height: 40),
                  ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _headline(BuildContext context, Eligible? found, bool failed) {
    final style = Theme.of(context).textTheme.headlineMedium;
    if (found == null) {
      return failed
          ? Text('지원할 수 있는 공지를\n불러오지 못했어요', style: style)
          : const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.s8,
              children: [Skeleton(width: 130, height: 26), Skeleton(width: 180, height: 26)],
            );
    }
    if (found.count == 0) return Text('맞는 공지가 올라오면\n여기에 보여요', style: style);
    return Text.rich(
      TextSpan(
        text: '지금 ',
        children: [
          TextSpan(
            text: '${found.count}건',
            style: TextStyle(color: context.colors.fgBrand),
          ),
          const TextSpan(text: '에\n지원할 수 있어요'),
        ],
      ),
      style: style,
    );
  }

  Widget _slots(BuildContext context, ProfileField? blank) {
    final colors = context.colors;
    final grade = me.grade;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.symmetric(horizontal: BorderSide(color: colors.strokeWeak)),
      ),
      // 칸이 좁아 더 키우면 이름이 한 글자씩 끊긴다
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _Slot(
                  iconPath: _gradePath,
                  label: '학년',
                  value: grade == null ? '–' : '$grade학년',
                  color: colors.fgNeutral,
                ),
              ),
              for (final field in ProfileField.values) ...[
                const VerticalDivider(width: 1),
                Expanded(child: _profileSlot(context, field, field == blank)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _profileSlot(BuildContext context, ProfileField field, bool next) {
    final colors = context.colors;
    final entry = me.profile[field];
    final kind = entry?.kind ?? '';
    return _Slot(
      iconPath: field.iconPath,
      label: kind.isEmpty ? _slotNames[field]! : kind,
      value: entry?.value ?? '넣기',
      // 빈 칸이 여럿이어도 먼저 채울 칸 하나만 강조한다
      color: next ? colors.fgBrand : (entry == null ? colors.fgMuted : colors.fgNeutral),
      onTap: () => onEdit(field),
    );
  }
}

class _Slot extends StatelessWidget {
  const _Slot({required this.iconPath, required this.label, required this.value, required this.color, this.onTap});

  final String iconPath;
  final String label;
  final String value;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final valueStyle = value.length > 4 ? textTheme.bodyMedium : textTheme.titleLarge;
    return MergeSemantics(
      child: Semantics(
        button: onTap != null,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 112),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4, vertical: AppSpace.s12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: AppSpace.s4,
                children: [
                  LineIcon(iconPath, size: 28, color: color),
                  Text(label, textAlign: TextAlign.center, style: textTheme.bodyMedium),
                  Text(
                    value,
                    textAlign: TextAlign.center,
                    style: valueStyle?.copyWith(color: color, fontWeight: AppFont.extraBold),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Notices extends StatelessWidget {
  const _Notices(this.found);

  final Eligible found;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    // 마감이 가까운 순서. 마감일을 모르는 공지는 뒤로 간다
    final far = DateTime(9999);
    final rows = [...found.notices]..sort((a, b) => (a.applyEnd ?? far).compareTo(b.applyEnd ?? far));
    final can = [
      for (final row in rows)
        if (row.eligible) row,
    ];
    final check = [
      for (final row in rows)
        if (!row.eligible) row,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 추천은 5건까지만 와서, 전체 수보다 적으면 일부라고 알린다
        if (can.isNotEmpty && can.length < found.count) Text('먼저 볼 공지 ${can.length}건', style: textTheme.bodyMedium),
        for (final row in can) _NoticeRow(row),
        if (can.isEmpty && found.count == 0)
          _Row(
            iconPath: _searchPath,
            title: '궁금한 공지 물어보기',
            detail: '조건이 달라도 공지는 모두 찾아볼 수 있어요',
            trailing: const LineIcon(_arrowPath, size: 20),
            onTap: () => context.go('/'),
          ),
        if (check.isNotEmpty)
          ExpansionTile(
            // 따로 두지 않으면 내 정보가 남긴 스크롤 자리를 펼침 상태로 읽어 깨진다
            key: const PageStorageKey('check'),
            title: Text('확인이 필요한 공지 ${check.length}건', style: textTheme.bodyLarge),
            tilePadding: EdgeInsets.zero,
            shape: const Border(),
            collapsedShape: const Border(),
            children: [for (final row in check) _NoticeRow(row)],
          ),
      ],
    );
  }
}

String _dueText(DateTime? applyEnd) {
  if (applyEnd == null) return '원문 확인';
  final now = seoulNow();
  final left = DateTime.utc(
    applyEnd.year,
    applyEnd.month,
    applyEnd.day,
  ).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
  if (left < 0) return '마감됐어요';
  return left == 0 ? '오늘까지' : '$left일 남음';
}

class _NoticeRow extends StatelessWidget {
  const _NoticeRow(this.notice);

  final EligibleNotice notice;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final why = notice.eligible
        ? (notice.matched.isEmpty ? '지원할 수 있어요' : '${notice.matched.join(', ')} 조건이 맞아요')
        : (notice.unknown.isEmpty ? '확인이 필요해요' : '확인할 조건: ${notice.unknown.join(', ')}');
    return _Row(
      iconPath: notice.category.iconPath,
      title: notice.title,
      detail: why,
      trailing: Text(
        _dueText(notice.applyEnd),
        textAlign: TextAlign.end,
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(fontWeight: AppFont.bold, color: notice.applyEnd == null ? colors.fgSubtle : colors.fgBrand),
      ),
      onTap: () => context.push('/notices/${Uri.encodeComponent(notice.id)}'),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.iconPath,
    required this.title,
    required this.detail,
    required this.trailing,
    required this.onTap,
  });

  final String iconPath;
  final String title;
  final String detail;
  final Widget trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
        child: Row(
          spacing: AppSpace.s14,
          children: [
            LineIcon(iconPath, size: 26),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: textTheme.bodyLarge),
                  Text(detail, style: textTheme.bodyMedium),
                ],
              ),
            ),
            // 큰 글자에서도 제목 자리가 남게 오른쪽 글의 폭을 묶는다
            ConstrainedBox(
              // Android는 큰 값을 덜 키우므로 글자 크기 값을 키워서 곱한다
              constraints: BoxConstraints(maxWidth: MediaQuery.textScalerOf(context).scale(11) * 8),
              child: trailing,
            ),
          ],
        ),
      ),
    );
  }
}
