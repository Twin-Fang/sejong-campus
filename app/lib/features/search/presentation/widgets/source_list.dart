import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/widgets/notice_snack_bar.dart';
import '../../../notice/domain/entities/notice.dart';
import '../../../notice/domain/entities/notice_category.dart';
import '../../../saves/presentation/widgets/save_button.dart';
import '../../domain/entities/search_answer.dart';

// 식당 출처는 웹 안의 주소(/cafeteria)라서 웹 주소를 앞에 붙인다
final _webBase = Uri.parse('https://www.sejong-campus.chuseok22.com');

/// 출처 목록. 번호는 응답에 나온 순서다.
class SourceList extends StatelessWidget {
  const SourceList({super.key, required this.sources, this.rowKeys, this.highlighted});

  final List<SearchSource> sources;

  /// 답 속 출처 번호를 눌렀을 때 옮겨 갈 줄.
  final List<GlobalKey>? rowKeys;
  final int? highlighted;

  Future<void> _open(BuildContext context, SearchSource source) async {
    final id = source.documentId;
    if (id != null) {
      context.push('/notices/$id');
      return;
    }
    if (await openWebLink(_webBase.resolve(source.url).toString())) return;
    if (context.mounted) showNotice(context, '지금은 열지 못했어요. 잠시 뒤 다시 시도해 주세요.');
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
    return '${source.description} · ${source.url.startsWith('/') ? '메뉴 보기' : '교수진 페이지 보기'}';
  }

  @override
  Widget build(BuildContext context) {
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
              onTap: () => _open(context, source),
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
