import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../domain/entities/knowledge.dart';
import '../../domain/entities/knowledge_board.dart';
import '../../domain/entities/knowledge_detail.dart';
import '../../knowledge_providers.dart';

/// 저장하거나 열어 본 공지. 로그인마다 따로 두어서 앞 학생의 값이 잠깐도 보이지 않는다.
class KnowledgeNotifier extends AsyncNotifier<Knowledge> {
  KnowledgeNotifier(this.token);

  final String token;

  @override
  Future<Knowledge> build() async =>
      token.isEmpty ? const Knowledge(groups: []) : ref.watch(knowledgeRepositoryProvider).getKnowledge();

  /// 그래프의 점은 두고 저장 표시만 바꾼다. 실패하면 되돌리고 까닭을 돌려준다.
  Future<String?> toggleSave(KnowledgeNotice notice) async {
    final repository = ref.read(knowledgeRepositoryProvider);
    void mark(bool saved) => state = AsyncData(state.requireValue.withSaved(notice.id, saved));
    mark(!notice.saved);
    try {
      await repository.setSaved(notice.id, !notice.saved);
      return null;
    } catch (error) {
      if (ref.mounted) mark(notice.saved);
      return errorMessageOf(error);
    }
  }
}

final knowledgeProvider = AsyncNotifierProvider.autoDispose.family<KnowledgeNotifier, Knowledge, String>(
  KnowledgeNotifier.new,
);

// ponytail: 공지마다 상세를 따로 받는다. 저장이 수백 건이 되면 /api/me/activity가 조건과 서류를 함께 주게 바꾼다
final knowledgeDetailProvider = FutureProvider.autoDispose.family<KnowledgeDetail, ({String token, String id})>(
  (ref, key) => ref.watch(knowledgeRepositoryProvider).getDetail(key.id),
);

/// 화면과 바텀시트가 같이 읽는 묶음. [needDetails]면 공지 상세까지 받아 둔다.
class KnowledgeBoard {
  KnowledgeBoard.watch(
    WidgetRef ref, {
    required String token,
    required this.knowledge,
    required Lens lens,
    required bool needDetails,
  }) : today = DateTime.now() {
    var loading = false;
    if (needDetails) {
      for (final notice in knowledge.notices) {
        final detail = ref.watch(knowledgeDetailProvider((token: token, id: notice.id)));
        final value = detail.value;
        if (value != null) {
          details[notice.id] = value;
        } else if (detail.hasError) {
          errors[notice.id] = detail.error!;
        } else {
          loading = true;
        }
      }
    }
    waiting = loading && lens.needsDetail;
    hubs = waiting ? const [] : hubsOf(lens, knowledge, details, today);
  }

  final Knowledge knowledge;
  final DateTime today;
  final details = <String, KnowledgeDetail>{};
  final errors = <String, Object>{};
  late final bool waiting;
  late final List<Hub> hubs;

  bool closed(KnowledgeNotice notice) => isClosed(notice, today, details[notice.id]);
}
