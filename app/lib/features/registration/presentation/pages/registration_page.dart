import 'dart:async';

import 'package:flutter/material.dart';
// 아래에서 묶인 오류를 풀 때 쓰는 것은 dart:async의 AsyncError다
import 'package:flutter_riverpod/flutter_riverpod.dart' hide AsyncError;
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../timetable/domain/entities/timetable.dart';
import '../../../timetable/presentation/providers/timetables_provider.dart';
import '../../../timetable/timetable_providers.dart';
import '../../domain/registration.dart';
import '../widgets/practice_view.dart';
import '../widgets/result_view.dart';
import '../widgets/subject_row.dart';

const _pickCount = 5, _majorCount = 3;
const _steps = ['59초에서 00초가 되면 바로 검색을 눌러요', '대기 순서를 기다려요', '과목마다 신청을 누르고 코드 네 자리를 넣어요', '재조회해서 신청한 과목을 확인하고 결과를 봐요'];

/// 섞은 뒤 앞에서 [count]개를 고른다. 같은 과목의 다른 분반은 하나만 남긴다.
List<Lecture> _pickSome(Iterable<Lecture> lectures, int count) {
  final byCourse = {for (final lecture in lectures.toList()..shuffle()) lecture.courseNumber: lecture};
  return byCourse.values.take(count).toList();
}

/// 수강신청 연습. 시간표나 내 학과의 강의로 실제와 같은 순서를 연습한다. 학교에는 아무것도 보내지 않는다.
class RegistrationPage extends ConsumerStatefulWidget {
  const RegistrationPage({super.key, this.timetableId});

  /// 시간표 화면에서 넘어왔으면 그 시간표.
  final String? timetableId;

  @override
  ConsumerState<RegistrationPage> createState() => _RegistrationPageState();
}

class _RegistrationPageState extends ConsumerState<RegistrationPage> {
  late String? _pickedId = widget.timetableId;
  List<Lecture>? _random;
  bool _picking = false;
  List<Subject>? _subjects;
  Term? _term;
  PracticeResult? _result;

  Future<void> _pickRandom(Term term) async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final repository = ref.read(timetableRepositoryProvider);
      final (mine, general) = await (
        repository.searchLectures(term, ''),
        repository.searchLectures(term, generalDepartment),
      ).wait;
      final majors = _pickSome(mine.lectures.where((it) => !isGeneral(it)), _majorCount);
      final others = _pickSome(general.lectures.where(isGeneral), _pickCount - majors.length);
      if (mounted) setState(() => _random = [...majors, ...others]);
    } on ParallelWaitError<Object?, (AsyncError?, AsyncError?)> catch (error) {
      if (mounted) {
        AppHaptics.error();
        showErrorNotice(context, errorMessageOf((error.errors.$1 ?? error.errors.$2)!.error));
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _start(List<Lecture> lectures, Term term) => setState(() {
    _term = term;
    _result = null;
    _subjects = toSubjects(lectures);
  });

  void _leave() => setState(() {
    _result = null;
    _subjects = null;
  });

  @override
  Widget build(BuildContext context) {
    const title = '수강신청 연습';
    final async = ref.watch(timetablesProvider);
    final studentName = ref.watch(meProvider).value?.name;
    final subjects = _subjects, term = _term, result = _result;
    if (subjects != null && term != null) {
      if (result == null) {
        return PracticeView(
          subjects: subjects,
          term: term,
          studentName: studentName,
          onFinish: (result) => setState(() => _result = result),
          onStop: _leave,
        );
      }
      return BackScaffold(
        title: title,
        onBack: _leave,
        body: ResultView(
          subjects: subjects,
          result: result,
          onAgain: () => _start([for (final subject in subjects) subject.lecture], term),
          onLeave: _leave,
        ),
      );
    }
    final data = async.value;
    return BackScaffold(
      title: title,
      body: data != null
          ? _chooser(context, data)
          : async.hasError && !async.isLoading
          ? MessageView.error(
              async.error!,
              title: '연습할 강의를 불러오지 못했어요',
              onRetry: () => ref.invalidate(timetablesProvider),
            )
          : const SkeletonSections(),
    );
  }

  Widget _chooser(BuildContext context, Timetables data) {
    final textTheme = Theme.of(context).textTheme;
    final usable = [
      for (final row in data.timetables)
        if (row.lectures.isNotEmpty) row,
    ];
    final random = _random;
    final timetable = random != null
        ? null
        : usable.where((row) => row.id == _pickedId).firstOrNull ?? usable.firstOrNull;
    final lectures = random ?? timetable?.lectures ?? const <Lecture>[];
    final term =
        data.terms.where((it) => it.year == timetable?.year && it.code == timetable?.termCode).firstOrNull ??
        data.terms.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpace.s20),
            children: [
              Text(keepWords('실제 수강신청과 같은 순서로 미리 해 보세요. 연습이라 학교에는 신청되지 않아요.'), style: textTheme.bodyMedium),
              const SizedBox(height: AppSpace.s20),
              const _Steps(),
              const SizedBox(height: AppSpace.s32),
              Text('연습할 과목', style: textTheme.titleLarge),
              const SizedBox(height: AppSpace.s12),
              Wrap(
                spacing: AppSpace.s8,
                runSpacing: AppSpace.s8,
                children: [
                  for (final row in usable)
                    AppChip(
                      label: row.name,
                      selected: row.id == timetable?.id,
                      onTap: () => setState(() {
                        _pickedId = row.id;
                        _random = null;
                      }),
                    ),
                  AppChip(
                    label: '무작위로 $_pickCount과목',
                    selected: random != null,
                    onTap: _picking ? null : () => _pickRandom(data.terms.first),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.s8),
              for (final (index, lecture) in lectures.indexed) ...[
                if (index > 0) const Divider(),
                SubjectRow(lecture: lecture),
              ],
              if (lectures.isEmpty) ...[
                Text(keepWords('시간표를 짜면 그 과목으로 연습할 수 있어요.'), style: textTheme.bodyMedium),
                Align(
                  alignment: Alignment.centerLeft,
                  child: AppLinkButton(label: '시간표 짜기', arrow: true, onPressed: () => context.push('/timetable')),
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, AppSpace.s20, AppSpace.s12),
          child: AppButton(label: '연습 시작하기', onPressed: lectures.isEmpty ? null : () => _start(lectures, term)),
        ),
      ],
    );
  }
}

class _Steps extends StatelessWidget {
  const _Steps();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpace.s20),
      decoration: BoxDecoration(color: colors.bgNeutralWeak, borderRadius: BorderRadius.circular(AppRadius.r4)),
      child: Column(
        spacing: AppSpace.s12,
        children: [
          for (final (index, step) in _steps.indexed)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.s10,
              children: [
                Text('${index + 1}', style: textTheme.bodyLarge?.copyWith(color: colors.fgBrand)),
                Expanded(child: Text(keepWords(step), style: textTheme.bodyLarge)),
              ],
            ),
        ],
      ),
    );
  }
}
