import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/format.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/leave_guard.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../domain/entities/exam.dart';
import '../../exam_providers.dart';
import '../providers/exam_data_providers.dart';

// 서버(FilePurpose.EXAM_MATERIAL)의 한도와 같다
const _maxFiles = 5;
const _maxBytes = 10 * 1024 * 1024;
const _maxDescription = 500;
const _extensions = ['pdf', 'jpg', 'jpeg', 'png'];
const _removePath = 'M6 6l12 12M18 6L6 18';

/// 족보 올리기. 들은 과목을 고른 다음 종류, 교수, 설명, 파일을 넣는다.
class ExamUploadPage extends ConsumerStatefulWidget {
  const ExamUploadPage({super.key});

  @override
  ConsumerState<ExamUploadPage> createState() => _ExamUploadPageState();
}

typedef _Draft = ({String instructor, String description, ExamCourse? course, ExamKind? kind, List<ExamFile> files});

class _ExamUploadPageState extends ConsumerState<ExamUploadPage> with KeepsDraft<ExamUploadPage, _Draft> {
  final _instructor = TextEditingController();
  final _description = TextEditingController();
  ExamCourse? _course;
  ExamKind? _kind;
  List<ExamFile> _files = const [];
  bool _uploading = false;
  bool _busy = false;

  @override
  String get draftName => '족보';

  @override
  _Draft get draft =>
      (instructor: _instructor.text, description: _description.text, course: _course, kind: _kind, files: _files);

  @override
  set draft(_Draft kept) {
    _instructor.text = kept.instructor;
    _description.text = kept.description;
    _course = kept.course;
    _kind = kept.kind;
    _files = kept.files;
  }

  @override
  void dispose() {
    _instructor.dispose();
    _description.dispose();
    super.dispose();
  }

  void _pickCourse(ExamCourse? course) {
    _instructor.clear();
    setState(() => _course = course);
  }

  /// 고르면 바로 올리고, 자료를 올릴 때 id로 붙인다. 붙이지 않은 파일은 서버가 하루 뒤에 지운다.
  /// 사진 보관함과 파일 앱이 달라 [photos]로 나눠 연다.
  Future<void> _add({required bool photos}) async {
    try {
      final picked = await FilePicker.pickFiles(
        type: photos ? FileType.image : FileType.custom,
        allowedExtensions: photos ? null : _extensions,
        // 아이폰의 HEIC 사진은 서버가 받지 않아 JPG로 바꿔 받는다
        darwinOptions: const DarwinOptions(assetRepresentationMode: DarwinAssetRepresentationMode.compatible),
      );
      if (picked.isEmpty || !mounted) return;
      if (_files.length + picked.length > _maxFiles) {
        showErrorNotice(context, '파일은 $_maxFiles개까지 붙일 수 있어요.');
        return;
      }
      setState(() => _uploading = true);
      for (final file in picked) {
        final bytes = await file.readAsBytes();
        if (!mounted) return;
        if (bytes.length > _maxBytes) {
          showErrorNotice(context, '파일 하나에 10MB까지 올릴 수 있어요.');
          break;
        }
        final uploaded = await ref.read(examRepositoryProvider).upload((name: file.name, bytes: bytes));
        if (!mounted) return;
        setState(() => _files = [..._files, uploaded]);
      }
    } on PlatformException {
      if (mounted) showErrorNotice(context, '파일을 열지 못했어요. 잠시 뒤 다시 시도해 주세요.');
    } catch (error) {
      if (mounted) showErrorNotice(context, errorMessageOf(error));
    }
    if (mounted) setState(() => _uploading = false);
  }

  Future<void> _submit(ExamCourse course, ExamKind kind) async {
    final container = ProviderScope.containerOf(context);
    setState(() => _busy = true);
    try {
      final id = await ref.read(examRepositoryProvider).create((
        kind: kind,
        courseNumber: course.courseNumber,
        instructor: _instructor.text.trim(),
        description: _description.text.trim(),
        fileIds: [for (final file in _files) file.id],
      ));
      container
        ..invalidate(examListProvider)
        // 받은 크레딧을 머리줄에도 보인다
        ..invalidate(meProvider);
      if (!mounted) return;
      AppHaptics.success();
      showNotice(context, '자료를 올렸어요');
      context.pushReplacement('/exams/$id');
    } catch (error) {
      AppHaptics.error();
      if (!mounted) return;
      showErrorNotice(context, errorMessageOf(error));
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(examCoursesProvider);
    final found = async.isReloading ? null : async.value;
    final course = _course;
    if (course != null) {
      return BackScaffold(title: '자료 올리기', onBack: () => _pickCourse(null), body: _form(course));
    }
    return BackScaffold(
      title: '자료 올리기',
      // 과목만 다시 고르면 적은 것이 남는다. 이 화면에서 나갈 때 묻는다
      body: LeaveGuard(
        isChanged: () => _kind != null || _description.text.isNotEmpty || _files.isNotEmpty,
        child: found != null
            ? _courses(found)
            : async.hasError && !async.isLoading
            ? MessageView.error(
                async.error!,
                title: '들은 과목을 불러오지 못했어요',
                onRetry: () => ref.invalidate(examCoursesProvider),
              )
            : const SkeletonList(),
      ),
    );
  }

  Widget _courses(ExamCourses found) {
    if (!found.received) {
      return MessageView(
        title: '어떤 과목의 자료예요?',
        message: '학교에서 성적과 시간표를 받으면 들은 과목의 자료를 올릴 수 있어요.',
        actionLabel: '성적과 시간표 받기',
        onAction: () => context.go('/me'),
      );
    }
    if (found.courses.isEmpty) {
      return const MessageView(title: '어떤 과목의 자료예요?', message: '수업을 들으면 여기에서 고를 수 있어요.');
    }
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.all(AppSpace.s20),
          child: Text('어떤 과목의 자료예요?', style: textTheme.headlineSmall),
        ),
        for (final course in found.courses)
          InkWell(
            onTap: () => _pickCourse(course),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(course.name, style: textTheme.bodyLarge),
                  Text(course.termName, style: textTheme.bodyMedium),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _form(ExamCourse course) {
    final textTheme = Theme.of(context).textTheme;
    final label = textTheme.bodyMedium?.copyWith(fontWeight: AppFont.semibold);
    final instructors = ref.watch(examInstructorsProvider(course.courseNumber)).value;
    // 교수가 한 명뿐이면 고른 것으로 둔다
    if (instructors != null && instructors.length == 1 && _instructor.text.isEmpty) {
      _instructor.text = instructors.first;
    }
    final kind = _kind;
    final ready =
        kind != null &&
        _instructor.text.trim().isNotEmpty &&
        _description.text.trim().isNotEmpty &&
        _files.isNotEmpty &&
        !_uploading &&
        !_busy;
    final canAdd = !_uploading && _files.length < _maxFiles;
    return Column(
      children: [
        Expanded(
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.all(AppSpace.s20),
            children: [
              Text(course.name, style: textTheme.headlineSmall),
              Text(course.termName, style: textTheme.bodyMedium),
              const SizedBox(height: AppSpace.s24),
              Text('자료 종류', style: label),
              const SizedBox(height: AppSpace.s8),
              Wrap(
                spacing: AppSpace.s8,
                runSpacing: AppSpace.s8,
                children: [
                  for (final it in ExamKind.values)
                    AppChip(label: it.label, selected: kind == it, onTap: () => setState(() => _kind = it)),
                ],
              ),
              const SizedBox(height: AppSpace.s20),
              if (instructors == null)
                Text('교수님을 불러오고 있어요', style: textTheme.bodyMedium)
              else if (instructors.isEmpty)
                AppTextField(label: '교수님', controller: _instructor, maxLength: 50, onChanged: (_) => setState(() {}))
              else ...[
                Text('교수님', style: label),
                const SizedBox(height: AppSpace.s8),
                Wrap(
                  spacing: AppSpace.s8,
                  runSpacing: AppSpace.s8,
                  children: [
                    for (final name in instructors)
                      AppChip(
                        label: name,
                        selected: _instructor.text == name,
                        onTap: () => setState(() => _instructor.text = name),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: AppSpace.s20),
              AppTextField(
                label: '어떤 자료예요?',
                hint: '중간고사인지 기말고사인지, 풀이가 있는지 적어 주세요',
                controller: _description,
                keyboardType: TextInputType.multiline,
                minLines: 4,
                maxLines: 8,
                maxLength: _maxDescription,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: AppSpace.s4),
              Text('${_description.text.length} / $_maxDescription', style: textTheme.bodyMedium),
              const SizedBox(height: AppSpace.s20),
              Text(_uploading ? '올리고 있어요' : '파일 ${_files.length}/$_maxFiles개 · 하나에 10MB까지', style: label),
              for (final file in _files)
                Row(
                  spacing: AppSpace.s8,
                  children: [
                    Expanded(child: Text(file.name, style: textTheme.bodyLarge)),
                    Text(sizeLabel(file.sizeBytes), style: textTheme.bodyMedium),
                    IconButton(
                      tooltip: '${file.name} 빼기',
                      onPressed: _uploading
                          ? null
                          : () => setState(() => _files = [..._files.where((it) => it.id != file.id)]),
                      icon: const LineIcon(_removePath, size: AppSpace.s20),
                    ),
                  ],
                ),
              const SizedBox(height: AppSpace.s8),
              Row(
                spacing: AppSpace.s8,
                children: [
                  Expanded(
                    child: AppButton(
                      label: '사진 넣기',
                      neutral: true,
                      onPressed: canAdd ? () => _add(photos: true) : null,
                    ),
                  ),
                  Expanded(
                    child: AppButton(
                      label: '파일 넣기',
                      neutral: true,
                      onPressed: canAdd ? () => _add(photos: false) : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.s20),
              Text(
                'PDF와 사진을 올릴 수 있어요. 첫 파일의 첫 장은 흐리게 미리 보여요. 저작권자가 삭제를 요청하면 바로 숨기고, 삭제가 확정되면 번 크레딧을 회수해요.',
                style: textTheme.bodyMedium,
              ),
              Center(
                child: AppLinkButton(label: '다른 과목 고르기', onPressed: () => _pickCourse(null)),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(AppSpace.s20),
          child: AppButton(label: '자료 올리기', onPressed: ready ? () => _submit(course, kind) : null),
        ),
      ],
    );
  }
}
