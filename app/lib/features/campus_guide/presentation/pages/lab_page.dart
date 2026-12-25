import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/professor.dart';
import '../providers/campus_guide_data_providers.dart';
import '../widgets/fact_row.dart';
import '../widgets/outside_link.dart';

/// 밖에서 모은 주소라 http와 https만 링크로 건다.
final _webUrl = RegExp('^https?://', caseSensitive: false);

/// 연구실 상세. 학과 페이지에 없는 값은 줄을 빼고 아래에 한 번에 알린다.
class LabPage extends ConsumerWidget {
  const LabPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final professor = ref.watch(professorProvider(id));
    return BackScaffold(
      body: professor.when(
        loading: () => const SkeletonDetail(facts: 4),
        error: (error, _) => error is AppException && error.statusCode == 404
            ? MessageView(
                scene: SolidScene.gone,
                title: '연구실을 찾지 못했어요',
                message: '주소가 바뀌었을 수 있어요. 홈에서 궁금한 것을 물어보세요.',
                actionLabel: '홈으로 가기',
                onAction: () => context.go('/'),
              )
            : MessageView.error(error, title: '연구실을 불러오지 못했어요', onRetry: () => ref.invalidate(professorProvider(id))),
        data: (found) => _body(context, found),
      ),
    );
  }

  Widget _body(BuildContext context, Professor found) {
    final textTheme = Theme.of(context).textTheme;
    final homepage = found.homepageUrl;
    final phdkim = found.phdkimUrl;
    final hasHomepage = homepage != null && _webUrl.hasMatch(homepage);
    final missing = [
      if (found.researchField.isEmpty) '연구분야',
      if (found.office.isEmpty) '연구실 위치',
      if (!hasHomepage) '홈페이지',
    ];
    Widget value(String text) => Text(keepWords(text), style: textTheme.bodyLarge);
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s32),
      children: [
        Semantics(header: true, child: Text('${found.name} ${found.position}', style: textTheme.headlineMedium)),
        const SizedBox(height: AppSpace.s16),
        FactRow('소속', value(found.departments.join(', '))),
        if (found.major.isNotEmpty) FactRow('세부 전공', value(found.major)),
        if (found.researchField.isNotEmpty) FactRow('연구분야', value(found.researchField)),
        if (found.office.isNotEmpty) FactRow('연구실 위치', value(found.office)),
        if (hasHomepage)
          Align(
            alignment: Alignment.centerLeft,
            child: OutsideLink(label: '홈페이지 열기', url: homepage),
          ),
        if (phdkim != null && _webUrl.hasMatch(phdkim))
          Align(
            alignment: Alignment.centerLeft,
            child: OutsideLink(label: '김박사넷에서 보기', url: phdkim),
          ),
        if (_webUrl.hasMatch(found.sourceUrl))
          Align(
            alignment: Alignment.centerLeft,
            child: OutsideLink(label: '학과 교수진 페이지 보기', url: found.sourceUrl),
          ),
        if (missing.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s16),
          MutedText('${missing.join(', ')}는 학과 페이지에서 찾지 못했어요.'),
        ],
        const SizedBox(height: AppSpace.s16),
        for (final (label, path) in [('이 연구실의 모집 글 보기', '/graduate/recruits'), ('모집 글 쓰기', '/graduate/recruits/write')])
          Align(
            alignment: Alignment.centerLeft,
            child: AppLinkButton(
              label: label,
              arrow: true,
              onPressed: () => context.push(Uri(path: path, queryParameters: {'lab': id}).toString()),
            ),
          ),
      ],
    );
  }
}
