import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../domain/entities/evaluation.dart';
import '../../evaluation_providers.dart';

final evaluationsProvider = FutureProvider.autoDispose<EvaluationTerm>((ref) {
  ref.watch(sessionTokenProvider);
  return ref.watch(evaluationRepositoryProvider).getEvaluations();
});

/// 이미 확인한 답이 있으면 초안을 만들지 않게 [needsDraft]를 거짓으로 준다.
typedef EvaluationSheetKey = ({EvaluationCourse course, bool needsDraft});
typedef EvaluationSheet = ({EvaluationForm form, EvaluationDraft? draft});

/// 한 과목의 문항과 초안. 초안은 거들 뿐이라 만들지 못해도 직접 답할 수 있다.
final evaluationSheetProvider = FutureProvider.autoDispose.family<EvaluationSheet, EvaluationSheetKey>((
  ref,
  key,
) async {
  ref.watch(sessionTokenProvider);
  final repository = ref.watch(evaluationRepositoryProvider);
  final form = await repository.getForm(key.course);
  if (!form.reviewed || !key.needsDraft) return (form: form, draft: null);
  try {
    return (form: form, draft: await repository.draft(key.course));
  } catch (_) {
    return (form: form, draft: null);
  }
});
