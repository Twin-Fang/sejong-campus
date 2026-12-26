import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/links/open_link.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../student_news/presentation/student_news_labels.dart';
import '../../domain/entities/admin.dart';
import '../providers/admin_providers.dart';
import '../widgets/admin_files.dart';
import '../widgets/admin_paged.dart';
import '../widgets/admin_parts.dart';
import 'admin_applications_page.dart' show askReason;

/// 확인할 학생 소식의 목록. 올라간 소식을 고친 것도 있다.
class AdminStudentNewsListPage extends ConsumerStatefulWidget {
  const AdminStudentNewsListPage({super.key});

  @override
  ConsumerState<AdminStudentNewsListPage> createState() => _AdminStudentNewsListPageState();
}

class _AdminStudentNewsListPageState extends ConsumerState<AdminStudentNewsListPage> {
  int _pages = 1;

  @override
  Widget build(BuildContext context) => AdminScaffold(
    title: '학생 소식 신청',
    onRefresh: () async {
      ref.invalidate(adminStudentNewsProvider);
      await ref.read(adminStudentNewsProvider(0).future).then((_) {}, onError: (_) {});
    },
    children: pagedRows(
      pages: [for (var page = 0; page < _pages; page++) ref.watch(adminStudentNewsProvider(page))],
      empty: '확인할 신청을 모두 봤어요',
      row: (application) => AdminItem(
        title: application.content.title,
        about: '${application.isEdit ? '고친 신청 · ' : ''}${application.hostName}',
        tail: pastText(application.appliedAt),
        onTap: () => context.push('/admin/student-news-application', extra: application),
      ),
      onMore: () => setState(() => _pages++),
      onRetry: () => ref.invalidate(adminStudentNewsProvider(_pages - 1)),
    ),
  );
}

/// 학생 소식 하나를 승인하거나 돌려보낸다. 나머지 관리는 웹에서 한다.
class AdminStudentNewsPage extends ConsumerStatefulWidget {
  const AdminStudentNewsPage({super.key, required this.application});

  final StudentNewsApplication application;

  @override
  ConsumerState<AdminStudentNewsPage> createState() => _AdminStudentNewsPageState();
}

class _AdminStudentNewsPageState extends ConsumerState<AdminStudentNewsPage> with AdminAction {
  Future<void> _approve() async {
    final confirmed = await showConfirmDialog(
      context,
      title: '${widget.application.content.title} 소식을 승인할까요?',
      message: widget.application.isEdit ? '올라가 있는 소식이 고친 내용으로 바뀌어요.' : '학생 소식에 바로 올라가고 로그인한 학생이 볼 수 있어요.',
      confirmLabel: '승인하기',
    );
    if (confirmed && mounted) await _finish(null, '승인했어요');
  }

  Future<void> _reject() async {
    final reason = await askReason(context, widget.application.content.title);
    if (reason != null && mounted) await _finish(reason, '신청을 돌려보냈어요');
  }

  Future<void> _finish(String? reason, String done) async {
    final container = ProviderScope.containerOf(context);
    final handled = await run(
      () => ref.read(adminRepositoryProvider).handleStudentNews(widget.application, reason: reason),
    );
    refreshAdminWork(container);
    if (!handled || !mounted) return;
    showNotice(context, done);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final StudentNewsApplication(:content, :hostName, :isHostOpen, :student, :posterPaths, :isEdit, :appliedAt) =
        widget.application;
    return AdminScaffold(
      title: '학생 소식 신청',
      footer: [
        ButtonPair(
          side: AppButton(label: '돌려보내기', neutral: true, onPressed: isBusy ? null : _reject),
          main: AppButton(label: '승인하기', onPressed: isBusy ? null : _approve),
        ),
      ],
      children: [
        AdminNote('${content.kind.label} · ${pastText(appliedAt)} ${isEdit ? '고쳐서 신청' : '신청'}'),
        if (!isHostOpen) const AdminNote('공식 계정을 멈추거나 지워서 학생에게 보이지 않아요. 계정을 다시 연 뒤에 승인할 수 있어요.'),
        AdminQuote(content.title, isStrong: true),
        AdminFiles([
          for (final (index, path) in posterPaths.indexed)
            (name: '포스터 ${index + 1}', contentType: 'image/jpeg', sizeBytes: 0, path: path),
        ]),
        AdminQuote(content.description),
        AdminFacts([
          (label: '언제', value: periodText(content), note: ''),
          (label: '어디서', value: content.place ?? '적지 않았어요', note: ''),
          (label: '올린 이름', value: hostName, note: isHostOpen ? '' : '멈추거나 지운 계정'),
          (label: '신청한 학생', value: student ?? '탈퇴한 학생', note: ''),
        ]),
        if (content.linkUrl case final url?)
          AppRow(label: '링크 열기', description: url, onTap: () => openLink(context, url)),
      ],
    );
  }
}
