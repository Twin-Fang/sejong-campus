import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/leave_guard.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../domain/entities/inquiry.dart';
import '../../inquiry_providers.dart';
import '../providers/inquiry_data_providers.dart';
import '../providers/inquiry_environment_provider.dart';
import '../widgets/environment_facts.dart';
import '../widgets/inquiry_photo_field.dart';

const _maxLength = 2000;
const _later = '지금은 보내지 못했어요. 잠시 뒤 다시 시도해 주세요.';

typedef _Draft = ({InquiryType type, String content, List<UploadedPhoto> photos});

/// 문의하기. 종류와 내용, 사진이 한 화면에 있고 종류를 바꿔도 적은 것이 남는다.
class InquiryFormPage extends ConsumerStatefulWidget {
  const InquiryFormPage({super.key});

  @override
  ConsumerState<InquiryFormPage> createState() => _InquiryFormPageState();
}

class _InquiryFormPageState extends ConsumerState<InquiryFormPage> with KeepsDraft<InquiryFormPage, _Draft> {
  final _content = TextEditingController();
  var _type = InquiryType.question;
  var _photos = <UploadedPhoto>[];
  var _uploading = false;
  var _sending = false;

  @override
  String get draftName => '문의';

  @override
  _Draft get draft => (type: _type, content: _content.text, photos: _photos);

  @override
  set draft(_Draft kept) {
    _type = kept.type;
    _content.text = kept.content;
    _photos = kept.photos;
  }

  @override
  void dispose() {
    _content.dispose();
    super.dispose();
  }

  Future<void> _upload(List<PlatformFile> files) async {
    final room = maxInquiryImages - _photos.length;
    if (files.length > room) showErrorNotice(context, '사진은 $maxInquiryImages장까지 넣을 수 있어요.');
    setState(() => _uploading = true);
    final repository = ref.read(inquiryRepositoryProvider);
    for (final file in files.take(room)) {
      // 한 장이 실패해도 나머지는 올린다
      try {
        final path = file.path!;
        final id = await repository.uploadImage(path, file.name);
        if (!mounted) return;
        setState(() => _photos = [..._photos, (id: id, path: path)]);
      } catch (error) {
        if (!mounted) return;
        showErrorNotice(context, errorMessageOf(error));
      }
    }
    setState(() => _uploading = false);
  }

  Future<void> _send(InquiryEnvironment? environment) async {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _sending = true);
    try {
      final id = await ref
          .read(inquiryRepositoryProvider)
          .send(
            type: _type,
            content: _content.text.trim(),
            imageIds: [for (final photo in _photos) photo.id],
            environment: environment,
          );
      if (!mounted) return;
      AppHaptics.success();
      showNotice(context, _type == InquiryType.bug ? '오류 제보를 보냈어요' : '문의를 보냈어요');
      ref.invalidate(inquiriesProvider);
      context.pushReplacement('/me/inquiries/$id');
    } catch (error) {
      if (!mounted) return;
      AppHaptics.error();
      final code = error is AppException ? error.statusCode ?? 500 : 500;
      showErrorNotice(context, code < 500 ? errorMessageOf(error) : _later);
      setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: AppFont.semibold);
    final bug = _type == InquiryType.bug;
    final environment = bug ? ref.watch(inquiryEnvironmentProvider) : null;
    // 함께 보내는 정보가 화면에 보인 뒤에 보낸다. 받지 못했으면 빼고 보낸다
    final waiting = _uploading || _sending || (environment?.isLoading ?? false);
    return BackScaffold(
      title: '문의하기',
      body: LeaveGuard(
        isChanged: () => _content.text.isNotEmpty || _photos.isNotEmpty,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpace.s20),
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  Text('종류', style: label),
                  const SizedBox(height: AppSpace.s8),
                  Wrap(
                    spacing: AppSpace.s8,
                    runSpacing: AppSpace.s8,
                    children: [
                      for (final type in InquiryType.values)
                        AppChip(label: type.label, selected: type == _type, onTap: () => setState(() => _type = type)),
                    ],
                  ),
                  const SizedBox(height: AppSpace.s20),
                  AppTextField(
                    label: '내용',
                    hint: bug ? '무엇을 하다가 어떻게 됐는지 적어 주세요.' : '궁금한 점이나 바라는 점을 적어 주세요.',
                    controller: _content,
                    maxLength: _maxLength,
                    minLines: 5,
                    maxLines: 10,
                    keyboardType: TextInputType.multiline,
                  ),
                  const SizedBox(height: AppSpace.s20),
                  Text('사진', style: label),
                  const SizedBox(height: AppSpace.s8),
                  InquiryPhotoField(
                    photos: _photos,
                    uploading: _uploading,
                    onPicked: _upload,
                    onRemove: (removed) =>
                        setState(() => _photos = [..._photos.where((photo) => photo.id != removed.id)]),
                  ),
                  if (environment?.value case final environment?) ...[
                    const SizedBox(height: AppSpace.s24),
                    EnvironmentFacts(environment),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s20),
              child: ValueListenableBuilder(
                valueListenable: _content,
                builder: (_, content, _) => AppButton(
                  label: _sending ? '보내고 있어요' : '${_type.label} 보내기',
                  onPressed: waiting || content.text.trim().isEmpty ? null : () => _send(environment?.value),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
