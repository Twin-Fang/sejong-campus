import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../club/domain/entities/club.dart' show ClubGrade;
import '../../../market/presentation/widgets/form_fields.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../showcase/domain/entities/showcase.dart' show ShowcaseCategory;
import '../../domain/entities/admin.dart';
import '../providers/admin_providers.dart';
import '../widgets/admin_paged.dart';
import '../widgets/admin_parts.dart';

const _maxReason = 200;

ClubGrade? _gradeOf(String? code) => ClubGrade.values.where((grade) => grade.code == code).firstOrNull;

/// 동아리 운영진 신청의 목록.
class AdminClubsPage extends ConsumerWidget {
  const AdminClubsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => AdminLoader(
    title: '동아리 신청',
    value: ref.watch(adminClubsProvider),
    onRetry: () => ref.invalidate(adminClubsProvider),
    builder: (applications) => AdminScaffold(
      title: '동아리 신청',
      onRefresh: () => ref.refresh(adminClubsProvider.future).then((_) {}, onError: (_) {}),
      children: [
        if (applications.isEmpty) const AdminNote('확인할 신청을 모두 봤어요'),
        for (final application in applications) ...[
          AdminItem(
            title: application.clubName,
            about: '${application.student.name} · ${pastText(application.createdAt)}',
            tail: '${_gradeOf(application.gradeCode)?.label ?? application.role} 신청',
            onTap: () => context.push('/admin/club-application', extra: application),
          ),
          const Divider(),
        ],
      ],
    ),
  );
}

/// 동아리 신청 하나. 권한을 골라 승인하거나 이유를 적어 돌려보낸다. 회장이 있으면 회장으로 승인할 수 없다.
class AdminClubPage extends ConsumerStatefulWidget {
  const AdminClubPage({super.key, required this.application});

  final ClubApplication application;

  @override
  ConsumerState<AdminClubPage> createState() => _AdminClubPageState();
}

class _AdminClubPageState extends ConsumerState<AdminClubPage> with AdminAction {
  late final _asked = _gradeOf(widget.application.gradeCode);
  late ClubGrade? _grade = _asked == ClubGrade.president && widget.application.president != null ? null : _asked;

  Future<void> _approve(ClubGrade grade) async {
    final ClubApplication(:student, :clubName, :id) = widget.application;
    final confirmed = await showConfirmDialog(
      context,
      title: '${student.name} 님을 $clubName ${_as(grade)} 승인할까요?',
      message: '동아리 소개와 글, 부원 명단을 관리할 수 있어요.',
      confirmLabel: '승인하기',
    );
    if (confirmed && mounted) {
      await _finish(() => ref.read(adminRepositoryProvider).approveClub(id, grade.code), '${_as(grade)} 승인했어요');
    }
  }

  Future<void> _reject() async {
    final reason = await askReason(context, widget.application.clubName);
    if (reason != null && mounted) {
      await _finish(() => ref.read(adminRepositoryProvider).rejectClub(widget.application.id, reason), '신청을 돌려보냈어요');
    }
  }

  Future<void> _finish(Future<void> Function() action, String done) async {
    final container = ProviderScope.containerOf(context);
    final handled = await run(action);
    refreshAdminWork(container);
    if (!handled || !mounted) return;
    showNotice(context, done);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final ClubApplication(:clubName, :student, :president, :evidence, :role, :createdAt) = widget.application;
    final grade = _grade, asked = _asked;
    return AdminScaffold(
      title: '동아리 신청',
      footer: [
        ButtonPair(
          side: AppButton(label: '돌려보내기', neutral: true, onPressed: isBusy ? null : _reject),
          main: AppButton(
            label: grade == null ? '권한을 골라 주세요' : '${_as(grade)} 승인하기',
            onPressed: isBusy || grade == null ? null : () => _approve(grade),
          ),
        ),
      ],
      children: [
        AdminNote('${pastText(createdAt)} 신청'),
        AdminQuote(clubName, isStrong: true),
        AdminQuote(evidence),
        AdminFacts([
          personFact('신청한 학생', student),
          if (asked == null) (label: '적은 직책', value: role, note: ''),
          (label: '지금 회장', value: president ?? '아직 없어요', note: ''),
        ]),
        const SizedBox(height: AppSpace.s8),
        const SectionGap(),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s16, AppSpace.s20, AppSpace.s4),
          child: ChipField(
            label: '어떤 권한을 줄까요?',
            options: [
              for (final grade in ClubGrade.values.reversed)
                if (grade != ClubGrade.president || president == null) (grade, grade.label),
            ],
            selected: grade,
            onSelect: (grade) => setState(() => _grade = grade),
          ),
        ),
        if (president != null) AdminNote('이미 회장이 있어 회장으로는 승인할 수 없어요. 회장은 $president 님이 앱에서 넘겨줄 수 있어요.', isStrong: true),
        if (asked != null) AdminNote(grade == asked ? '학생이 신청한 권한이에요.' : '학생은 ${asked.label} 권한을 신청했어요.'),
      ],
    );
  }
}

// "운영진으로", "회장으로". 모두 받침이 있다
String _as(ClubGrade grade) => '${grade.label}으로';

/// 세종 앱 모음 신청의 목록.
class AdminShowcasesPage extends ConsumerStatefulWidget {
  const AdminShowcasesPage({super.key});

  @override
  ConsumerState<AdminShowcasesPage> createState() => _AdminShowcasesPageState();
}

class _AdminShowcasesPageState extends ConsumerState<AdminShowcasesPage> {
  int _pages = 1;

  @override
  Widget build(BuildContext context) => AdminScaffold(
    title: '세종 앱 모음 신청',
    onRefresh: () async {
      ref.invalidate(adminShowcasesProvider);
      await ref.read(adminShowcasesProvider(0).future).then((_) {}, onError: (_) {});
    },
    children: pagedRows(
      pages: [for (var page = 0; page < _pages; page++) ref.watch(adminShowcasesProvider(page))],
      empty: '확인할 신청을 모두 봤어요',
      row: (application) => AdminItem(
        title: application.name,
        about: application.maker,
        tail: pastText(application.createdAt),
        onTap: () => context.push('/admin/showcase-application', extra: application),
      ),
      onMore: () => setState(() => _pages++),
      onRetry: () => ref.invalidate(adminShowcasesProvider(_pages - 1)),
    ),
  );
}

/// 세종 앱 모음 신청 하나를 공개하거나 돌려보낸다.
class AdminShowcasePage extends ConsumerStatefulWidget {
  const AdminShowcasePage({super.key, required this.application});

  final ShowcaseApplication application;

  @override
  ConsumerState<AdminShowcasePage> createState() => _AdminShowcasePageState();
}

class _AdminShowcasePageState extends ConsumerState<AdminShowcasePage> with AdminAction {
  Future<void> _approve() async {
    final confirmed = await showConfirmDialog(
      context,
      title: '${widget.application.name} 서비스를 공개할까요?',
      message: '세종 앱 모음에 바로 올라가고 모든 학생이 볼 수 있어요.',
      confirmLabel: '승인하기',
    );
    if (confirmed && mounted) await _finish(null, '서비스를 공개했어요');
  }

  Future<void> _reject() async {
    final reason = await askReason(context, widget.application.name);
    if (reason != null && mounted) await _finish(reason, '신청을 돌려보냈어요');
  }

  Future<void> _finish(String? reason, String done) async {
    final container = ProviderScope.containerOf(context);
    final handled = await run(
      () => ref.read(adminRepositoryProvider).handleShowcase(widget.application, reason: reason),
    );
    refreshAdminWork(container);
    if (!handled || !mounted) return;
    showNotice(context, done);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final application = widget.application;
    final category = ShowcaseCategory.values.asNameMap()[application.categoryCode.toLowerCase()];
    return AdminScaffold(
      title: '세종 앱 모음 신청',
      footer: [
        ButtonPair(
          side: AppButton(label: '돌려보내기', neutral: true, onPressed: isBusy ? null : _reject),
          main: AppButton(label: '승인하기', onPressed: isBusy ? null : _approve),
        ),
      ],
      children: [
        AdminNote('${category?.label ?? '기타'} · ${pastText(application.createdAt)} 신청'),
        AdminQuote(application.name, isStrong: true),
        if (application.imageUrl case final url?)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s8),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.r3),
              child: Image.network(
                url,
                semanticLabel: '${application.name} 이미지',
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ),
        AdminQuote(application.summary),
        AdminQuote(application.description),
        AdminFacts([(label: '만든 사람', value: application.maker, note: '')]),
        for (final url in application.urls)
          AppRow(label: '주소 열기', description: url, onTap: () => openLink(context, url)),
      ],
    );
  }
}

/// 돌려보내는 이유를 묻는다. 닫으면 null이다.
Future<String?> askReason(BuildContext context, String name) => showReasonSheet(
  context,
  title: '$name 신청을 돌려보낼까요?',
  message: '적은 이유는 신청한 학생에게 그대로 보여요.',
  label: '돌려보내는 이유',
  hint: '예: 임원인지 볼 수 있는 자료를 더해 주세요',
  action: '돌려보내기',
);

/// 학생에게 보일 이유를 적고 [action]을 누른다. 닫으면 null이다.
Future<String?> showReasonSheet(
  BuildContext context, {
  required String title,
  required String message,
  required String label,
  required String hint,
  required String action,
  int maxLength = _maxReason,
}) => showAppBottomSheet<String>(
  context,
  builder: (_) =>
      _ReasonSheet(title: title, message: message, label: label, hint: hint, action: action, maxLength: maxLength),
);

class _ReasonSheet extends StatefulWidget {
  const _ReasonSheet({
    required this.title,
    required this.message,
    required this.label,
    required this.hint,
    required this.action,
    required this.maxLength,
  });

  final String title;
  final String message;
  final String label;
  final String hint;
  final String action;
  final int maxLength;

  @override
  State<_ReasonSheet> createState() => _ReasonSheetState();
}

class _ReasonSheetState extends State<_ReasonSheet> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final reason = _reason.text.trim();
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s12,
        children: [
          Text(keepWords(widget.title), style: textTheme.titleLarge),
          Text(keepWords(widget.message), style: textTheme.bodyMedium),
          AppTextField(
            label: widget.label,
            hint: widget.hint,
            controller: _reason,
            maxLength: widget.maxLength,
            minLines: 3,
            maxLines: 6,
            onChanged: (_) => setState(() {}),
          ),
          ButtonPair(
            side: AppButton(label: '닫기', neutral: true, onPressed: () => Navigator.pop(context)),
            main: AppButton(
              label: widget.action,
              onPressed: reason.isEmpty ? null : () => Navigator.pop(context, reason),
            ),
          ),
        ],
      ),
    );
  }
}
