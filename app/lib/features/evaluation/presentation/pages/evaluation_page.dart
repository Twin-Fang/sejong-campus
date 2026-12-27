import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/leave_guard.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../classroom/presentation/providers/classroom_data_providers.dart';
import '../../../classroom/presentation/widgets/school_connect_view.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/evaluation.dart';
import '../../evaluation_providers.dart';
import '../providers/evaluation_data_providers.dart';
import '../widgets/evaluation_course_form.dart';
import '../widgets/prefix_section.dart';

const _unconfirmed = '등록됐는지 확인하지 못했어요. 학사정보시스템에서 먼저 확인해 주세요.';

/// 학교 강의평가와 강의의견. 과목마다 확인한 답만 모아 한 번에 등록한다.
class EvaluationPage extends ConsumerStatefulWidget {
  const EvaluationPage({super.key});

  @override
  ConsumerState<EvaluationPage> createState() => _EvaluationPageState();
}

class _EvaluationPageState extends ConsumerState<EvaluationPage> {
  EvaluationCourse? _picked;
  Map<String, EvaluationInput> _confirmed = const {};
  Map<String, String> _failed = const {};
  String? _sending;

  Future<void> _submit(List<EvaluationCourse> ready) async {
    final agreed = await showConfirmDialog(
      context,
      title: '${ready.length}과목을 학교에 등록할까요?',
      message: '학사정보시스템에 바로 등록해요. 강의평가와 실명을 숨긴 강의의견은 등록한 뒤에 고치거나 지울 수 없어요.',
      confirmLabel: '등록하기',
    );
    if (!agreed || !mounted) return;
    final repository = ref.read(evaluationRepositoryProvider);
    final confirmed = _confirmed;
    final failed = <String, String>{};
    for (final course in ready) {
      if (mounted) setState(() => _sending = course.name);
      final input = confirmed[course.key]!;
      try {
        for (final survey in input.surveys) {
          await repository.submitSurvey(course, survey);
        }
        if (input.opinion case final opinion?) await repository.submitOpinion(course, opinion);
      } catch (error) {
        // 서버의 답을 받지 못했으면 등록됐을 수도 있다
        final answered = error is AppException && error.statusCode != null;
        failed[course.key] = answered ? error.message : _unconfirmed;
      }
    }
    if (!mounted) return;
    setState(() {
      _sending = null;
      _confirmed = const {};
      _failed = failed;
    });
    ref.invalidate(evaluationsProvider);
    final count = ready.length - failed.length;
    if (count > 0) {
      AppHaptics.success();
      showNotice(context, '$count과목을 학교에 등록했어요');
    } else {
      AppHaptics.error();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_picked case final picked?) {
      return EvaluationCourseForm(
        key: ValueKey(picked.key),
        course: picked,
        first: _confirmed[picked.key],
        onBack: () => setState(() => _picked = null),
        onConfirm: (input) => setState(() {
          _confirmed = {..._confirmed, picked.key: input};
          _picked = null;
        }),
      );
    }
    final async = ref.watch(evaluationsProvider);
    void reload() => ref.invalidate(evaluationsProvider);
    final Widget body;
    if (_sending case final name?) {
      body = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpace.s20,
          children: [
            const CircularProgressIndicator(),
            Semantics(liveRegion: true, child: MutedText('$name 과목을 등록하고 있어요', center: true)),
          ],
        ),
      );
    } else if (async.isLoading) {
      body = const SkeletonList();
    } else if (async.hasError) {
      body = isSchoolDisconnected(async.error)
          ? SchoolConnectView(onConnected: reload)
          : MessageView.error(async.error!, title: '강의평가를 불러오지 못했어요', onRetry: reload);
    } else {
      body = _list(async.requireValue);
    }
    return PopScope(
      canPop: _sending == null,
      child: BackScaffold(
        title: '학교 강의평가',
        onBack: _sending == null ? null : () {},
        body: LeaveGuard(isChanged: () => _sending == null && _confirmed.isNotEmpty, child: body),
      ),
    );
  }

  Widget _list(EvaluationTerm term) {
    if (!term.open) return const MessageView(message: '학교가 강의평가 기간을 열면 여기에서 할 수 있어요.');
    final textTheme = Theme.of(context).textTheme;
    final left = term.courses.where((it) => it.hasLeft).toList();
    final done = term.courses.where((it) => !it.hasLeft).toList();
    final ready = left.where((it) => _confirmed.containsKey(it.key)).toList();
    final to = term.to;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpace.s20),
            children: [
              MutedText(
                left.isEmpty
                    ? '모두 끝냈어요. 학교가 성적을 공개하면 내 정보에서 볼 수 있어요.'
                    : '${left.length}과목이 남았어요.${to == null ? '' : ' 강의평가는 ${to.month}월 ${to.day}일까지 할 수 있어요.'}',
              ),
              const SizedBox(height: AppSpace.s8),
              for (final course in left) ...[_leftRow(course), const Divider()],
              for (final (index, course) in done.indexed) ...[
                if (index > 0) const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  enabled: false,
                  title: Text(course.name),
                  subtitle: course.opinion == OpinionState.unknown ? const Text('강의의견은 학사정보시스템에서 확인해 주세요') : null,
                  trailing: Text(
                    course.opinion == OpinionState.unknown ? '확인 필요' : '끝냈어요',
                    style: textTheme.bodyMedium,
                  ),
                ),
              ],
              if (left.any((it) => it.hasOpinionLeft)) ...[
                const SizedBox(height: AppSpace.s20),
                const SectionGap(),
                const PrefixSection(),
              ],
            ],
          ),
        ),
        if (ready.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s20),
            child: AppButton(label: '${ready.length}과목 학교에 등록하기', onPressed: () => _submit(ready)),
          ),
      ],
    );
  }

  Widget _leftRow(EvaluationCourse course) {
    final textTheme = Theme.of(context).textTheme;
    final failed = _failed[course.key];
    final things = [if (course.hasSurveyLeft) '강의평가', if (course.hasOpinionLeft) '강의의견'].join(', ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(course.name),
          subtitle: Text('$things 남음'),
          trailing: Text(_confirmed.containsKey(course.key) ? '확인했어요' : '답하기', style: textTheme.bodyMedium),
          onTap: () => setState(() => _picked = course),
        ),
        if (failed != null)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.s12),
            child: Semantics(
              liveRegion: true,
              child: Text(keepWords(failed), style: textTheme.bodyMedium?.copyWith(color: context.colors.fgBrand)),
            ),
          ),
      ],
    );
  }
}
