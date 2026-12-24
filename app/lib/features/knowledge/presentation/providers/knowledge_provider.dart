import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/me_provider.dart';
import '../../../notice/domain/entities/notice.dart';
import '../../../notice/domain/entities/notice_detail.dart';
import '../../../notice/notice_providers.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../../saves/presentation/providers/saves_provider.dart';
import '../../../saves/saves_providers.dart';
import '../../domain/entities/knowledge.dart';
import '../../domain/entities/knowledge_board.dart';
import '../../knowledge_providers.dart';

/// 저장하거나 열어 본 공지.
final knowledgeProvider = FutureProvider.autoDispose<Knowledge>((ref) async {
  if (ref.watch(sessionTokenProvider) == null) return const Knowledge(groups: []);
  final repository = ref.watch(knowledgeRepositoryProvider);
  // 새로 붙음을 학생마다 세려고 누구인지만 본다. 내 정보를 받지 못해도 그래프는 보인다
  final memberId = await ref
      .watch(meProvider.selectAsync((me) => me?.id))
      .then<String?>((id) => id, onError: (Object _) => null);
  return repository.getKnowledge(memberId);
});

// 공지 상세 화면의 provider는 열어 본 기록을 남기므로 쓰지 않는다.
// ponytail: 공지마다 상세를 따로 받는다. 저장이 수백 건이 되면 /api/me/activity가 조건과 서류를 함께 주게 바꾼다
final knowledgeDetailProvider = FutureProvider.autoDispose.family<NoticeDetail, String>(
  (ref, id) => ref.watch(noticeRepositoryProvider).getNotice(id, loggedIn: ref.watch(sessionTokenProvider) != null),
);

/// 화면과 바텀시트가 같이 읽는 묶음. [needDetails]면 공지 상세까지 받아 둔다.
class KnowledgeBoard {
  KnowledgeBoard.watch(WidgetRef ref, {required this.knowledge, required Lens lens, required bool needDetails})
    : today = seoulNow() {
    // 로그인이 바뀌어 다시 받는 동안의 값은 앞 학생의 것이라 쓰지 않는다. 다시 받지 못했으면 보던 값을 둔다
    _savedIds = ref
        .watch(savesProvider)
        .when(
          skipError: true,
          data: (rows) => {for (final row in rows) row.id},
          error: (_, _) => null,
          loading: () => null,
        );
    var loading = false;
    if (needDetails) {
      for (final notice in knowledge.notices) {
        final detail = ref.watch(knowledgeDetailProvider(notice.id));
        detail.when(
          skipError: true,
          data: (detail) => details[notice.id] = detail,
          error: (error, _) {
            errors[notice.id] = error;
            if (detail.isLoading) retrying = true;
          },
          loading: () => loading = true,
        );
      }
    }
    waiting = loading && lens.needsDetail;
    hubs = waiting ? const [] : hubsOf(lens, knowledge, details, today);
  }

  /// 첫 소개의 예시. 서버에 묻지 않고 받은 값만으로 묶는다.
  KnowledgeBoard.sample({
    required this.knowledge,
    required Lens lens,
    required Map<String, NoticeDetail> details,
    required this.today,
  }) {
    this.details.addAll(details);
    _savedIds = null;
    waiting = false;
    hubs = hubsOf(lens, knowledge, this.details, today);
  }

  final Knowledge knowledge;
  final DateTime today;
  final details = <String, NoticeDetail>{};
  final errors = <String, Object>{};

  /// 받지 못한 공지를 다시 받는 중.
  bool retrying = false;
  late final Set<String>? _savedIds;
  late final bool waiting;
  late final List<Hub> hubs;

  /// 저장 목록을 아직 받지 못했으면 활동에 적힌 것을 따른다.
  bool saved(KnowledgeNotice notice) => _savedIds?.contains(notice.id) ?? notice.saved;

  bool closed(KnowledgeNotice notice) => isClosed(notice, today, details[notice.id]);

  /// 마감 칸의 글.
  String due(KnowledgeNotice notice) {
    final status = notice.notice.status;
    return status == NoticeStatus.current ? dueText(notice.applyEnd, today) : status.label;
  }
}
