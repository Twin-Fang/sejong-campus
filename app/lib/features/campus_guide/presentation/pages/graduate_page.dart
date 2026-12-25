import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../notice/domain/entities/notice.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../../notice/presentation/widgets/loadable.dart';
import '../../domain/entities/graduate_school.dart';
import '../providers/campus_guide_data_providers.dart';
import '../widgets/fact_row.dart';
import '../widgets/folded.dart';
import '../widgets/outside_link.dart';

const _shownDepartments = 6;
const _ask = '원문에서 확인해 주세요';

typedef _Round = ({GraduateSchool school, Recruitment round});

/// 대학원 안내: 접수 중인 모집, 대학원 소개, 고른 대학원의 공지. 끝난 모집은 보이지 않는다.
class GraduatePage extends ConsumerStatefulWidget {
  const GraduatePage({super.key});

  @override
  ConsumerState<GraduatePage> createState() => _GraduatePageState();
}

class _GraduatePageState extends ConsumerState<GraduatePage> {
  String _picked = '일반대학원';

  @override
  Widget build(BuildContext context) {
    final schools = ref.watch(graduateSchoolsProvider);
    return BackScaffold(
      title: '대학원',
      body: switch (schools) {
        AsyncValue(value: final rows?) => _body(rows),
        AsyncValue(isLoading: true) => const SkeletonSections(),
        AsyncValue(:final error?) => MessageView.error(
          error,
          title: '대학원 정보를 불러오지 못했어요',
          onRetry: () => ref.invalidate(graduateSchoolsProvider),
        ),
        _ => const SizedBox.shrink(),
      },
    );
  }

  Widget _body(List<GraduateSchool> schools) {
    final rounds = <_Round>[
      for (final school in schools)
        for (final round in school.recruitments) (school: school, round: round),
    ];
    List<Widget> cards(RecruitmentState state) => [
      for (final row in rounds.where((r) => r.round.state == state)) ...[_RoundCard(row), const Divider()],
    ];
    final open = cards(RecruitmentState.open);
    final later = cards(RecruitmentState.notYet);
    final unknown = cards(RecruitmentState.unknown);
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpace.s32),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.s8,
            children: [
              const MutedText('대학원 홈페이지에서 AI가 뽑은 내용이에요. 지원하기 전에 원문을 꼭 확인해 주세요.'),
              AppLinkButton(label: '대학원 연구실 찾기', arrow: true, onPressed: () => context.push('/graduate/labs')),
              AppLinkButton(label: '연구실 모집 글 보기', arrow: true, onPressed: () => context.push('/graduate/recruits')),
            ],
          ),
        ),
        _Section('지금 접수하고 있어요', [
          if (open.isEmpty) const MutedText('새 모집이 시작되면 여기에 보여요. 지난 모집은 대학원 원문에서 볼 수 있어요.') else ...open,
        ]),
        if (later.isNotEmpty) _Section('곧 접수를 시작해요', later),
        if (unknown.isNotEmpty) _Section('접수 기간을 원문에서 확인해 주세요', unknown),
        const SectionGap(),
        _Section('대학원 소개', [
          for (final school in schools) ...[_SchoolIntro(school), const Divider()],
        ]),
        const SectionGap(),
        _Section('대학원 공지', [
          Wrap(
            spacing: AppSpace.s8,
            runSpacing: AppSpace.s8,
            children: [
              for (final school in schools)
                AppChip(
                  label: school.name,
                  selected: _picked == school.name,
                  onTap: () => setState(() => _picked = school.name),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.s12),
          Loadable(
            key: ValueKey(_picked),
            value: ref.watch(graduateNoticesProvider(_picked)),
            onRetry: () => ref.invalidate(graduateNoticesProvider(_picked)),
            builder: _notices,
          ),
        ]),
      ],
    );
  }

  Widget _notices(List<Notice> notices) {
    if (notices.isEmpty) return const MutedText('새 공지가 올라오면 여기에 보여요.');
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final notice in notices) ...[
          InkWell(
            onTap: () => context.push('/notices/${notice.id}'),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.s14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpace.s2,
                children: [
                  Text(keepWords(notice.title), style: textTheme.bodyLarge),
                  Text('${monthDay(notice.postedAt)} 게시', style: textTheme.bodyMedium),
                ],
              ),
            ),
          ),
          const Divider(),
        ],
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.children);

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppSpace.s20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text(keepWords(title), style: Theme.of(context).textTheme.titleLarge)),
        const SizedBox(height: AppSpace.s12),
        ...children,
      ],
    ),
  );
}

class _RoundCard extends StatelessWidget {
  const _RoundCard(this.row);

  final _Round row;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (:school, :round) = row;
    final period = periodLabel(round.applyStart, round.applyEnd, round.applyEndTime);
    final examDate = round.examDate;
    final resultDate = round.resultDate;
    final url = school.admissionUrl;
    // 확인한 때는 서울 날짜로 적는다
    final checkedAt = school.checkedAt?.toUtc().add(const Duration(hours: 9));
    Widget value(String text) => Text(keepWords(text), style: textTheme.bodyLarge);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (round.state == RecruitmentState.open)
            Text(leftLabel(round.applyEnd), style: textTheme.headlineMedium?.copyWith(color: context.colors.fgBrand)),
          Text(school.name, style: textTheme.titleLarge),
          Text(keepWords(round.name), style: textTheme.bodyLarge),
          const SizedBox(height: AppSpace.s8),
          FactRow('원서접수', value(period.isEmpty ? _ask : period)),
          // 일정표에는 시각이 없고 모집요강에만 오후 5시 마감이라고 적은 대학원이 있다
          if (round.applyEnd != null && round.applyEndTime == null) FactRow('마감 시각', value(_ask)),
          FactRow('전형일', value(examDate == null ? _ask : monthDay(examDate))),
          FactRow('합격자 발표', value(resultDate == null ? _ask : monthDay(resultDate))),
          if (url != null) OutsideLink(label: '원문 보기', url: url),
          if (checkedAt != null) Text('${monthDay(checkedAt)} 확인', style: textTheme.bodyMedium),
        ],
      ),
    );
  }
}

class _SchoolIntro extends StatelessWidget {
  const _SchoolIntro(this.school);

  final GraduateSchool school;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final GraduateSchool(:name, :introduction, :departments, :introductionUrl, :admissionUrl) = school;
    final names = Text(keepWords(departments.join(', ')), style: textTheme.bodyMedium);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.s8,
        children: [
          Text(name, style: textTheme.titleLarge),
          if (introduction == null)
            const MutedText('소개를 모으고 있어요. 나중에 다시 열어 주세요.')
          else ...[
            Text(keepWords(introduction), style: textTheme.bodyLarge),
            if (departments.length > _shownDepartments)
              Folded(title: '학과와 과정 ${departments.length}개 보기', children: [names])
            else if (departments.isNotEmpty)
              names,
            if (introductionUrl != null) OutsideLink(label: '소개 원문 보기', url: introductionUrl),
            if (admissionUrl != null) OutsideLink(label: '모집 원문 보기', url: admissionUrl),
          ],
        ],
      ),
    );
  }
}
