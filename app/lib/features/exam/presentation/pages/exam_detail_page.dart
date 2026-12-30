import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/format.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/image_viewer.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../domain/entities/exam.dart';
import '../../exam_providers.dart';
import '../providers/exam_data_providers.dart';
import '../widgets/exam_refund_sheet.dart';

const _reasons = ['시험과 상관없는 자료예요', '파일이 열리지 않아요', '내용이 부실해요', '저작권에 문제가 있어요', '개인정보가 있어요'];
const _filePath = 'M14 3H6v18h12V7zM14 3v4h4';
const _previewHeight = 360.0;
const _previewBlur = 6.0;

/// 족보 하나. 사기 전에는 흐린 첫 장과 설명만 보이고, 사면 파일을 받는다.
class ExamDetailPage extends ConsumerStatefulWidget {
  const ExamDetailPage({super.key, required this.id});

  final String id;

  @override
  ConsumerState<ExamDetailPage> createState() => _ExamDetailPageState();
}

class _ExamDetailPageState extends ConsumerState<ExamDetailPage> {
  bool _busy = false;

  /// 받고 있는 파일의 id.
  String? _opening;

  Future<void> _run(Future<void> Function() work, [String? done]) async {
    // 일하는 동안 화면을 떠나도 목록은 새로 받게 container를 먼저 잡는다
    final container = ProviderScope.containerOf(context);
    setState(() => _busy = true);
    try {
      await work();
      if (done != null && mounted) showNotice(context, done);
    } catch (error) {
      AppHaptics.error();
      if (mounted) showErrorNotice(context, errorMessageOf(error));
    }
    container
      ..invalidate(examDetailProvider(widget.id))
      ..invalidate(examListProvider);
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _buy(ExamDetail detail) async {
    final ok = await showConfirmDialog(
      context,
      title: '이 자료를 살까요?',
      message:
          '${commaText(detail.price)}크레딧을 써요. ${detail.refundRequestDays > 0 ? '파일이 열리지 않거나 설명과 다르면 ${detail.refundRequestDays}일 안에 환불을 요청할 수 있어요.' : '산 뒤에는 마음이 바뀌어도 돌려받을 수 없어요.'}',
      confirmLabel: '사기',
    );
    if (!ok || !mounted) return;
    final container = ProviderScope.containerOf(context);
    await _run(() => ref.read(examRepositoryProvider).purchase(widget.id, detail.price), '자료를 샀어요. 바로 받을 수 있어요.');
    // 남은 크레딧이 바뀌었다. 거절됐어도 다른 기기에서 이미 샀을 수 있다
    container.invalidate(meProvider);
  }

  Future<void> _report() async {
    final reason = await showAppBottomSheet<String>(
      context,
      builder: (context) => SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('왜 신고해요?', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AppSpace.s8),
            for (final reason in _reasons) AppRow(label: reason, onTap: () => Navigator.pop(context, reason)),
            const SizedBox(height: AppSpace.s12),
          ],
        ),
      ),
    );
    if (reason == null || !mounted) return;
    await _run(() => ref.read(examRepositoryProvider).report(widget.id, reason), '신고했어요. 확인할게요.');
  }

  Future<void> _requestRefund() async {
    final request = await showAppBottomSheet<ExamRefundRequest>(context, builder: (_) => const ExamRefundSheet());
    if (request == null || !mounted) return;
    await _run(
      () => ref.read(examRepositoryProvider).requestRefund(widget.id, request.reason, request.detail),
      '환불을 요청했어요. 확인할게요.',
    );
  }

  /// 사진은 앱에서 크게 보고, PDF는 기기에 저장해서 연다.
  Future<void> _open(ExamFile file) async {
    setState(() {
      _busy = true;
      _opening = file.id;
    });
    try {
      final bytes = await ref.read(examRepositoryProvider).getFile(widget.id, file.id);
      if (!mounted) return;
      setState(() => _opening = null);
      if (file.isImage) {
        await showImageViewer(context, (name: file.name, contentType: file.contentType, bytes: bytes));
      } else {
        await saveFile(context, (name: file.name, contentType: file.contentType, bytes: bytes));
      }
    } catch (error) {
      if (mounted) showErrorNotice(context, errorMessageOf(error));
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _opening = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(examDetailProvider(widget.id));
    final detail = async.isReloading ? null : async.value;
    return BackScaffold(title: '족보', body: detail != null ? _content(detail) : _waiting(async));
  }

  Widget _waiting(AsyncValue<ExamDetail> async) {
    if (!async.hasError || async.isLoading) {
      return const SkeletonDetail();
    }
    final error = async.error!;
    if (error is AppException && (error.statusCode == 404 || error.statusCode == 400)) {
      return const MessageView(scene: SolidScene.lost, message: '자료를 찾지 못했어요');
    }
    return MessageView.error(
      error,
      title: '자료를 불러오지 못했어요',
      onRetry: () => ref.invalidate(examDetailProvider(widget.id)),
    );
  }

  Widget _content(ExamDetail detail) {
    final exam = detail.exam;
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpace.s20),
            children: [
              Text(exam.courseName, style: textTheme.headlineSmall),
              const SizedBox(height: AppSpace.s4),
              Text('${exam.instructor} 교수님 · ${exam.termName} · ${exam.kind.label}', style: textTheme.bodyMedium),
              const SizedBox(height: AppSpace.s8),
              Text(
                '${exam.salesCount}명이 샀어요 · 좋아요 ${exam.likeCount} · 싫어요 ${exam.dislikeCount} · 파일 ${detail.fileCount}개',
                style: textTheme.bodyMedium,
              ),
              if (exam.hidden) ...[
                const SizedBox(height: AppSpace.s12),
                Text(
                  '신고나 저작권 삭제 요청을 받아 확인하고 있어요. 확인하는 동안에는 산 학생도 파일을 받을 수 없어요.',
                  style: textTheme.bodyMedium?.copyWith(color: colors.fgCritical),
                ),
              ],
              if (detail.refundStatus case final status?) ...[
                const SizedBox(height: AppSpace.s12),
                Text(status.label, style: textTheme.bodyLarge),
                Text(status.note, style: textTheme.bodyMedium),
              ],
              const SizedBox(height: AppSpace.s20),
              Text(detail.description, style: textTheme.bodyLarge),
              if (!detail.readable && detail.hasPreview) ...[
                const SizedBox(height: AppSpace.s20),
                _Preview(id: exam.id),
              ],
              if (detail.files.isNotEmpty) ...[
                const SizedBox(height: AppSpace.s20),
                for (final file in detail.files)
                  InkWell(
                    onTap: _busy ? null : () => _open(file),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: AppSpace.s14),
                      child: Row(
                        spacing: AppSpace.s10,
                        children: [
                          LineIcon(_filePath, color: colors.fgNeutral),
                          Expanded(child: Text(file.name, style: textTheme.bodyLarge)),
                          Text(_opening == file.id ? '받고 있어요' : sizeLabel(file.sizeBytes), style: textTheme.bodyMedium),
                        ],
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: AppSpace.s20),
              if (detail.owned) ...[
                _ratingButton(exam.id, ExamRating.like, '좋아요', on: detail.liked, count: exam.likeCount),
                const SizedBox(height: AppSpace.s8),
                _ratingButton(exam.id, ExamRating.dislike, '싫어요', on: detail.disliked, count: exam.dislikeCount),
              ],
              if (detail.mine && !exam.hidden)
                AppButton(
                  label: exam.onSale ? '판매 멈추기' : '다시 팔기',
                  neutral: true,
                  onPressed: _busy
                      ? null
                      : () => _run(
                          () => ref.read(examRepositoryProvider).setOnSale(exam.id, !exam.onSale),
                          exam.onSale ? '판매를 멈췄어요. 이미 산 학생은 계속 받을 수 있어요.' : '다시 팔아요',
                        ),
                ),
              if (detail.refundUntil case final until?) ...[
                const SizedBox(height: AppSpace.s20),
                Text('${_deadline(until)}까지 환불을 요청할 수 있어요.', textAlign: TextAlign.center, style: textTheme.bodyMedium),
                Center(
                  child: AppLinkButton(label: '환불 요청하기', onPressed: _busy ? null : _requestRefund),
                ),
              ],
              if (!detail.mine)
                Center(
                  child: AppLinkButton(label: '신고하기', onPressed: _busy ? null : _report),
                ),
            ],
          ),
        ),
        if (!detail.readable && exam.onSale)
          Padding(
            padding: const EdgeInsets.all(AppSpace.s20),
            child: AppButton(label: '${commaText(detail.price)}크레딧으로 사기', onPressed: _busy ? null : () => _buy(detail)),
          ),
      ],
    );
  }

  String _deadline(DateTime until) {
    final at = until.toUtc().add(const Duration(hours: 9));
    return '${at.month}월 ${at.day}일 ${'${at.hour}'.padLeft(2, '0')}:${'${at.minute}'.padLeft(2, '0')}';
  }

  Widget _ratingButton(String id, ExamRating rating, String label, {required bool on, required int count}) => AppButton(
    label: '${on ? '$label 눌렀어요' : label} $count',
    neutral: true,
    onPressed: _busy
        ? null
        : () {
            AppHaptics.light();
            _run(() => ref.read(examRepositoryProvider).setRating(id, rating, !on));
          },
  );
}

/// 서버가 이미 읽을 수 없게 줄여 보낸 그림이라 흐림은 보기 좋게 하는 용도다. 받지 못하면 그리지 않는다.
class _Preview extends ConsumerWidget {
  const _Preview({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bytes = ref.watch(examPreviewProvider(id)).value;
    if (bytes == null) return const Skeleton(height: _previewHeight, radius: AppRadius.r3);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.r3),
      child: Stack(
        alignment: Alignment.center,
        children: [
          ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: _previewBlur, sigmaY: _previewBlur),
            child: Image.memory(
              bytes,
              width: double.infinity,
              height: _previewHeight,
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
            ),
          ),
          // 미리보기 그림은 밝아서 어두운 화면에서도 글자가 보이게 바탕을 깐다
          DecoratedBox(
            decoration: BoxDecoration(
              color: context.colors.bgFloating,
              borderRadius: BorderRadius.circular(AppRadius.r3),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s8),
              child: Text('사면 볼 수 있어요', style: Theme.of(context).textTheme.bodyLarge),
            ),
          ),
        ],
      ),
    );
  }
}
