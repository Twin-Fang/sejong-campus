import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/refetch_on_return.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../auth/presentation/widgets/auth_layout.dart';
import '../../../classroom/presentation/widgets/school_connect_view.dart';
import '../../domain/entities/academic.dart';
import '../providers/current_classes_provider.dart';
import '../providers/me_data_providers.dart';
import 'current_grades_section.dart';
import 'detail_layout.dart';
import 'formats.dart';
import 'graduation_plan_card.dart';
import 'graduation_progress.dart';
import 'me_view.dart';
import '../../../timetable/domain/entities/timetable.dart' show isRunning;
import 'timetable_grid.dart';

/// 학사정보시스템의 내 성적과 이번 학기 시간표. 로그인할 때 서버가 받아 두고, 비밀번호를 확인하면 바로 받는다.
/// [view]가 time이면 시간표, grades면 성적과 졸업 요건이다.
class AcademicView extends ConsumerStatefulWidget {
  const AcademicView({super.key, required this.view});

  final MeView view;

  @override
  ConsumerState<AcademicView> createState() => _AcademicViewState();
}

class _AcademicViewState extends ConsumerState<AcademicView> {
  // 포털 비밀번호는 이 칸에만 두고, 값을 꺼내는 즉시, 동의를 철회한 뒤, 다른 탭으로 갈 때 비운다
  final _password = TextEditingController();
  bool _receiving = false;
  bool _withdrawing = false;
  bool _asking = false;
  bool _connecting = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  bool get _busy => _receiving || _withdrawing;

  Future<void> _receive() async {
    if (_busy) return;
    final password = _password.text;
    if (password.isEmpty) return showErrorNotice(context, '포털 비밀번호를 입력해 주세요.');
    _password.clear();
    setState(() => _receiving = true);
    // 받는 사이에 화면을 닫아도 새 값을 받게 먼저 잡아 둔다
    final container = ProviderScope.containerOf(context);
    String? error;
    try {
      await writeValue(container, academicProvider, (repository) => repository.receiveAcademic(password));
      // 직전 학기 평점이 바뀐다
      container.invalidate(meProvider);
      container.invalidate(eligibleProvider);
      // 새로 받은 요건으로 할 일과 다음 학기 과목을 다시 받는다
      container.invalidate(graduationPlanProvider);
      container.invalidate(nextCoursesProvider);
    } catch (caught) {
      error = errorMessageOf(caught);
    }
    if (!mounted) return;
    setState(() {
      _receiving = false;
      if (error == null) {
        _asking = false;
        // 받는 동안 다시 적은 것도 남기지 않는다
        _password.clear();
      }
    });
    if (error != null) showErrorNotice(context, error);
  }

  Future<void> _withdraw() async {
    final confirmed = await showConfirmDialog(
      context,
      title: '동의를 철회할까요?',
      message: '받아 둔 성적과 시간표, 졸업 요건을 모두 지우고, 앞으로 로그인할 때도 받지 않아요.',
      confirmLabel: '철회하기',
    );
    if (!confirmed || !mounted) return;
    setState(() => _withdrawing = true);
    final container = ProviderScope.containerOf(context);
    String? error;
    try {
      // 지운 뒤의 값은 알고 있다. 다시 받다 실패해 지운 성적이 남는 일이 없게 바로 넣는다
      await writeValue(container, academicProvider, (repository) async {
        await repository.withdrawAcademicConsent();
        return const Academic(consented: false);
      });
      // 직전 학기 평점이 바뀐다
      container.invalidate(meProvider);
      container.invalidate(eligibleProvider);
    } catch (caught) {
      error = errorMessageOf(caught);
    }
    if (!mounted) return;
    if (error == null) _password.clear();
    setState(() {
      _withdrawing = false;
      _asking = false;
    });
    if (error != null) showErrorNotice(context, error);
  }

  void _ask(bool asking) => setState(() {
    _asking = asking;
    _password.clear();
  });

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(academicProvider);
    final academic = currentOf(async);
    if (academic == null) {
      return DetailPending(async: async, onRetry: () => ref.invalidate(academicProvider));
    }
    if (_connecting) {
      return SchoolConnectView(
        onConnected: () {
          ref.invalidate(currentGradesProvider);
          setState(() => _connecting = false);
        },
      );
    }
    final result = academic.result;
    CurrentClasses? classes;
    if (widget.view == MeView.time) {
      final main = ref.watch(mainClassesProvider);
      if (!main.hasValue) return DetailPending(async: main, onRetry: () => ref.invalidate(mainClassesProvider));
      classes = ref.watch(currentClassesProvider);
    }
    final layout = DetailLayout(
      footer: [
        if (result == null)
          _receiveButton(academic.consented ? '성적 받기' : '동의하고 성적 받기')
        else if (_asking)
          PrevNextRow(
            prev: AppButton(label: '닫기', neutral: true, onPressed: () => _ask(false)),
            next: _receiveButton('새로 받기'),
          ),
      ],
      children: [
        if (result == null) ...[
          if (classes != null) ...[..._schedule(classes), const SizedBox(height: AppSpace.s24)],
          const MutedText('학사정보시스템의 내 성적과 이번 학기 시간표, 졸업 요건을 여기에서 바로 볼 수 있어요.'),
          const SizedBox(height: AppSpace.s20),
          ..._passwordFields(),
        ] else ...[
          if (_asking) ...[..._passwordFields(), const SizedBox(height: AppSpace.s24)],
          if (classes != null) ..._schedule(classes) else ..._record(result),
        ],
        if (academic.consented) ...[
          const SizedBox(height: AppSpace.s24),
          const Divider(),
          const SizedBox(height: AppSpace.s12),
          if (result != null) MutedText(_receivedOn(result.fetchedAt)),
          Wrap(
            spacing: AppSpace.s8,
            children: [
              if (result != null && !_asking) AppLinkButton(label: '새로 받기', onPressed: () => _ask(true)),
              AppLinkButton(label: '동의 철회하기', onPressed: _busy ? null : _withdraw),
            ],
          ),
        ],
      ],
    );
    // 탭 화면은 계속 살아 있어 적던 비밀번호가 남는다
    return RefetchOnReturn(path: '/me', onReturn: () {}, onLeave: _password.clear, child: layout);
  }

  Widget _receiveButton(String label) =>
      AppButton(label: _receiving ? '받는 중이에요' : label, onPressed: _busy ? null : _receive);

  List<Widget> _passwordFields() {
    return [
      AppTextField(
        label: '포털 비밀번호',
        controller: _password,
        obscureText: true,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _receive(),
      ),
      const SizedBox(height: AppSpace.s12),
      const MutedText('비밀번호는 암호화해서 보관하고, 학교에서 내 정보를 받을 때만 써요.'),
    ];
  }

  String _receivedOn(DateTime fetchedAt) {
    final day = fetchedAt.toUtc().add(const Duration(hours: 9));
    return '${day.month}월 ${day.day}일에 받았어요.';
  }

  List<Widget> _schedule(CurrentClasses classes) {
    final (:term, :courses) = classes;
    final credits = courses.fold<num>(0, (sum, course) => sum + (course.credits ?? 0));
    final unscheduled = [
      for (final course in courses)
        if (course.slots.isEmpty) course.name,
    ];
    return [
      Text(
        '${term.year}년 ${term.name}${courses.isEmpty ? '' : '에 ${creditText(credits)}학점을 들어요'}',
        style: Theme.of(context).textTheme.titleLarge,
      ),
      const SizedBox(height: AppSpace.s16),
      if (courses.isEmpty) const MutedText('이번 학기에 듣는 강의가 없어요.'),
      if (courses.any((course) => course.slots.isNotEmpty))
        TimetableGrid(courses: courses, showsNow: isRunning(term.year, term.name.startsWith('1') ? '10' : '20')),
      if (unscheduled.isNotEmpty) ...[
        const SizedBox(height: AppSpace.s12),
        MutedText('시간이 정해지지 않은 강의: ${unscheduled.join(', ')}'),
      ],
    ];
  }

  List<Widget> _record(AcademicResult result) {
    final textTheme = Theme.of(context).textTheme;
    return [
      BigNumbers([
        (label: '평균 평점', value: gradeText(result.averageGrade)),
        (label: '취득 학점', value: creditText(result.earnedCredits)),
      ]),
      const SizedBox(height: AppSpace.s8),
      MutedText(
        '전공 ${creditText(result.majorCredits ?? 0)}학점, 교양 ${creditText(result.generalCredits ?? 0)}학점을 땄어요. '
        '전공 평점은 ${gradeText(result.majorAverageGrade)}점이에요.',
      ),
      const SizedBox(height: AppSpace.s28),
      if (result.graduation != null) ...[const GraduationPlanCard(), const SizedBox(height: AppSpace.s28)],
      GraduationProgress(graduation: result.graduation),
      const SizedBox(height: AppSpace.s28),
      CurrentGradesSection(onConnect: () => setState(() => _connecting = true)),
      const SizedBox(height: AppSpace.s28),
      Text('학기별 성적', style: textTheme.titleLarge),
      const SizedBox(height: AppSpace.s4),
      if (result.semesters.isEmpty) const MutedText('아직 성적이 나온 학기가 없어요.'),
      for (final semester in result.semesters)
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          shape: const Border(),
          collapsedShape: const Border(),
          title: Text('${semester.term.year}년 ${semester.term.name}', style: textTheme.bodyLarge),
          subtitle: Text(
            '${creditText(semester.credits)}학점 · 평균 ${gradeText(semester.averageGrade)}',
            style: textTheme.bodyMedium,
          ),
          children: [
            for (final course in semester.courses)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
                child: MergeSemantics(
                  child: Row(
                    spacing: AppSpace.s12,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(course.name, style: textTheme.bodyLarge),
                            Text('${course.category} · ${creditText(course.credits)}학점', style: textTheme.bodyMedium),
                          ],
                        ),
                      ),
                      Text(course.grade, style: textTheme.titleLarge),
                    ],
                  ),
                ),
              ),
          ],
        ),
    ];
  }
}
