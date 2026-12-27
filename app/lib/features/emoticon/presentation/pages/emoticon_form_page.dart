import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../../club/presentation/widgets/club_form.dart';
import '../../domain/entities/emoticon.dart';
import '../../emoticon_providers.dart';
import '../providers/emoticon_data_providers.dart';
import '../widgets/emoticon_items_field.dart';

const _minEmoticons = 8;

/// 이모티콘 만들기. [id]가 있으면 고쳐서 다시 신청한다.
class EmoticonFormPage extends ConsumerWidget {
  const EmoticonFormPage({super.key, this.id});

  final String? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = this.id;
    if (id == null) return const _Form();
    return switch (ref.watch(emoticonApplicationsProvider)) {
      AsyncValue(value: final packs?, isReloading: false) => switch (packs
          .where((it) => it.id == id && it.status.isWaiting)
          .firstOrNull) {
        final pack? => _Form(initial: pack),
        null => const BackScaffold(
          body: MessageView(scene: SolidScene.lost, message: '고칠 이모티콘을 찾지 못했어요.'),
        ),
      },
      AsyncValue(isLoading: true) => const BackScaffold(title: '이모티콘 고치기', body: SkeletonForm()),
      AsyncValue(:final error?) => BackScaffold(
        body: MessageView.error(error, onRetry: () => ref.invalidate(emoticonApplicationsProvider)),
      ),
      _ => const SizedBox.shrink(),
    };
  }
}

class _Form extends ConsumerStatefulWidget {
  const _Form({this.initial});

  final MyEmoticonPack? initial;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> with KeepsDraft<_Form, Map<String, Object?>>, ClubDraft<_Form> {
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _summary = TextEditingController(text: widget.initial?.summary);
  late final _maker = TextEditingController(text: widget.initial?.maker);
  late List<EmoticonDraftItem> _items = [
    for (final it in widget.initial?.emoticons ?? const <Emoticon>[])
      (id: it.id, fileId: null, name: it.name, url: it.url),
  ];
  bool _isOriginal = false;
  bool _isKeepable = false;
  bool _isUploading = false;

  @override
  String get draftName => 'emoticon ${widget.initial?.id}';

  @override
  Map<String, Object?> get draft => {
    'name': _name.text,
    'summary': _summary.text,
    'maker': _maker.text,
    'items': [
      for (final it in _items) {'id': it.id, 'fileId': it.fileId, 'name': it.name, 'url': it.url},
    ],
  };

  @override
  set draft(Map<String, Object?> kept) {
    _name.text = kept['name']! as String;
    _summary.text = kept['summary']! as String;
    _maker.text = kept['maker']! as String;
    _items = [
      for (final it in (kept['items']! as List).cast<Map<String, Object?>>())
        (
          id: it['id'] as String?,
          fileId: it['fileId'] as String?,
          name: it['name']! as String,
          url: it['url']! as String,
        ),
    ];
  }

  @override
  void dispose() {
    _name.dispose();
    _summary.dispose();
    _maker.dispose();
    super.dispose();
  }

  Future<String?> _send() async {
    await ref.read(emoticonRepositoryProvider).apply(widget.initial?.id, (
      name: _name.text.trim(),
      summary: _summary.text.trim(),
      maker: _maker.text.trim(),
      items: _items,
    ));
    ref.invalidate(emoticonApplicationsProvider);
    return '/emoticons/applications';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isNew = widget.initial == null;
    final unnamed = _items.where((it) => it.name.trim().isEmpty).length;
    final missing = _items.length < _minEmoticons
        ? '그림을 ${_minEmoticons - _items.length}개 더 넣어 주세요'
        : unnamed > 0
        ? '그림 $unnamed개의 이름을 적어 주세요'
        : null;
    final heading = textTheme.titleMedium?.copyWith(fontWeight: AppFont.bold);
    Widget agree(String label, bool value, ValueChanged<bool> onChanged) => CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      title: Text(keepWords(label)),
      value: value,
      onChanged: (value) => setState(() => onChanged(value!)),
    );
    return ClubForm(
      title: isNew ? '이모티콘 만들기' : '이모티콘 고치기',
      submitLabel: isNew ? '신청하기' : '고친 내용 보내기',
      doneMessage: isNew ? '신청했어요. 확인하면 공개해요.' : '고친 내용을 보냈어요. 다시 확인할게요.',
      leaveTitle: '신청하지 않고 나갈까요?',
      leaveMessage: '적은 내용과 넣은 그림이 사라져요.',
      isDirty: isDirty,
      isReady:
          [_name, _summary, _maker].every((it) => it.text.trim().isNotEmpty) &&
          missing == null &&
          _isOriginal &&
          _isKeepable &&
          !_isUploading,
      onSubmit: _send,
      children: [
        if (widget.initial?.rejectReason case final reason?)
          Text(keepWords('돌려보낸 이유: $reason'), style: textTheme.bodyLarge),
        AppTextField(label: '이모티콘 이름', controller: _name, maxLength: 20, onChanged: redraw),
        AppTextField(label: '소개', controller: _summary, maxLength: 100, minLines: 1, maxLines: 3, onChanged: redraw),
        AppTextField(label: '만든 사람', controller: _maker, maxLength: 30, onChanged: redraw),
        Text(keepWords('적은 이름이 모두에게 보여요. 별명이나 팀 이름도 좋아요.'), style: textTheme.bodyMedium),
        Text('그림 ${_items.length}개', style: heading),
        Text(
          keepWords(
            '$_minEmoticons개부터 $maxEmoticons개까지, 가로와 세로가 같은 PNG나 WEBP 그림을 넣어 주세요. 하나에 1MB까지예요. 바탕이 투명하면 채팅에서 더 예뻐요.',
          ),
          style: textTheme.bodyMedium,
        ),
        EmoticonItemsField(
          items: _items,
          onChanged: (items) => setState(() => _items = items),
          onUploading: (isUploading) => setState(() => _isUploading = isUploading),
        ),
        if (missing != null && _items.isNotEmpty) Text(keepWords(missing), style: textTheme.bodyMedium),
        Text(keepWords('신청하기 전에 확인해 주세요'), style: heading),
        Column(
          children: [
            agree('직접 만든 그림이에요', _isOriginal, (value) => _isOriginal = value),
            agree('내려도 이미 받은 학생은 계속 쓸 수 있어요', _isKeepable, (value) => _isKeepable = value),
          ],
        ),
      ],
    );
  }
}
