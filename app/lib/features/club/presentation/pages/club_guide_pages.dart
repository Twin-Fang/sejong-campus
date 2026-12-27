import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_member_view.dart';
import '../widgets/club_paged_list.dart';
import '../widgets/club_parts.dart';

/// 세종캠퍼스가 회장과 부회장에게 보낸 안내. 새로 회장단이 된 사람도 지난 안내를 본다.
class ClubGuidesPage extends StatelessWidget {
  const ClubGuidesPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) => BackScaffold(
    title: '세종캠퍼스 안내',
    body: ClubPagedList(
      page: (page) => clubGuidesProvider((clubId: id, page: page)),
      what: '안내를',
      empty: '세종캠퍼스가 안내를 보내면 여기에 보여요.',
      row: (guide) => ClubTapRow(
        title: guide.title,
        about: ago(guide.createdAt),
        state: guide.read ? '' : '새 안내',
        isTodo: true,
        onTap: () => context.push('/clubs/$id/manage/guides/${guide.id}'),
      ),
    ),
  );
}

class ClubGuidePage extends ConsumerWidget {
  const ClubGuidePage({super.key, required this.id, required this.guideId});

  final String id;
  final String guideId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = clubGuideProvider((clubId: id, id: guideId));
    // 열면 읽은 것이 되니 할 일과 목록의 "새 안내"를 다시 받는다
    ref.listen(provider, (before, now) {
      if (now.hasValue && !(before?.hasValue ?? false)) refreshActivity(ref);
    });
    final textTheme = Theme.of(context).textTheme;
    return ClubMemberView(
      title: '세종캠퍼스 안내',
      what: '안내를',
      provider: provider,
      builder: (guide, _) => [
        Semantics(header: true, child: Text(keepWords(guide.title), style: textTheme.headlineMedium)),
        ClubNote('세종캠퍼스 · ${whenText(guide.createdAt)}'),
        const SizedBox(height: AppSpace.s12),
        Text(keepWords(guide.content), style: textTheme.bodyLarge),
      ],
    );
  }
}
