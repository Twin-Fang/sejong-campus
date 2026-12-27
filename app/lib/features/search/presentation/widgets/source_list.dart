import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../campus_guide/campus_guide_providers.dart';
import '../../../campus_guide/domain/entities/professor.dart';
import '../../../notice/domain/entities/notice.dart';
import '../../../notice/domain/entities/notice_category.dart';
import '../../../saves/presentation/widgets/save_button.dart';
import '../../domain/entities/search_answer.dart';

/// 출처 목록. 번호는 응답에 나온 순서다.
class SourceList extends ConsumerWidget {
  const SourceList({super.key, required this.sources, this.rowKeys, this.highlighted});

  final List<SearchSource> sources;

  /// 답 속 출처 번호를 눌렀을 때 옮겨 갈 줄.
  final List<GlobalKey>? rowKeys;
  final int? highlighted;

  Future<void> _open(BuildContext context, WidgetRef ref, SearchSource source) async {
    if (source.documentId case final id?) return context.push<void>('/notices/$id');
    final labId = source.url.startsWith('/') ? null : await _labIdOf(ref, source);
    if (context.mounted) await openLink(context, labId == null ? source.url : '/graduate/labs/$labId');
  }

  // 교수 출처에는 교수 번호가 없어 교수 목록에서 찾는다. 찾지 못하면 학과 페이지를 연다
  Future<String?> _labIdOf(WidgetRef ref, SearchSource source) async {
    try {
      final professors = await ref.read(campusGuideRepositoryProvider).getProfessors();
      bool isSource(Professor one) => one.sourceUrl == source.url && '${one.name} ${one.position}' == source.title;
      return professors.where(isSource).firstOrNull?.id;
    } on AppException {
      return null;
    }
  }

  // 출처에는 공지의 일부만 온다. 나머지는 저장한 뒤 다시 받는 저장 목록이 채운다
  Notice _notice(SearchSource source) => Notice(
    id: source.documentId!,
    title: source.title,
    category: source.category ?? NoticeCategory.general,
    source: '',
    organization: '',
    postedAt: DateTime.now(),
    applyStart: null,
    applyEnd: null,
    applyEndTime: null,
    status: source.expired ? NoticeStatus.expired : NoticeStatus.current,
    url: source.url,
  );

  String _detail(SearchSource source) {
    if (source.documentId != null) {
      return '${source.category?.label ?? '공지'} · 공지 보기';
    }
    final action = source.url == '/cafeteria' ? '메뉴 보기' : (source.url.startsWith('/') ? '화면 열기' : '연구실 보기');
    return '${source.description} · $action';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, source) in sources.indexed)
          Material(
            key: rowKeys?[index],
            color: highlighted == index ? colors.bgNeutralWeak : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.r3),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.r3),
              onTap: () => _open(context, ref, source),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8, vertical: AppSpace.s10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 24,
                      child: Text('${index + 1}', style: textTheme.bodyLarge?.copyWith(color: colors.fgBrand)),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text.rich(
                            TextSpan(
                              text: source.title,
                              children: [
                                if (source.expired)
                                  TextSpan(
                                    text: '  마감됐어요',
                                    style: textTheme.bodyMedium?.copyWith(color: colors.fgSubtle),
                                  ),
                              ],
                            ),
                            style: textTheme.bodyLarge,
                          ),
                          Text(_detail(source), style: textTheme.bodyMedium),
                        ],
                      ),
                    ),
                    if (source.documentId != null) SaveButton(notice: _notice(source)),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
