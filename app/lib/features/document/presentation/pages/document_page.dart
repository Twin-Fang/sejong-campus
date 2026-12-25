import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../domain/entities/document_block.dart';
import '../../document_providers.dart';

// 문서끼리는 "../privacy/"처럼 가리킨다
final _sibling = RegExp(r'^\.\./([\w-]+)/');

/// 약관, 개인정보처리방침, 계정 삭제 안내, 지원. 로그인하지 않아도 본다.
class DocumentPage extends ConsumerWidget {
  const DocumentPage({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final blocks = ref.watch(documentProvider(name)).value ?? const [];
    return BackScaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s40),
        child: _Document(blocks),
      ),
    );
  }
}

class _Document extends StatelessWidget {
  _Document(this.blocks) : _anchors = {for (final block in blocks) ?block.anchor: GlobalObjectKey(block)};

  final List<DocumentBlock> blocks;
  final Map<String, GlobalKey> _anchors;

  void _open(BuildContext context, String href) {
    final target = href.startsWith('#') ? _anchors[href.substring(1)]?.currentContext : null;
    if (target != null) {
      Scrollable.ensureVisible(target, duration: AppMotion.of(context, AppMotion.normal), curve: AppMotion.easing);
    } else {
      final sibling = _sibling.firstMatch(href)?[1];
      openLink(context, sibling == null ? href : '/$sibling');
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [for (final block in blocks) _block(context, block)],
  );

  Widget _block(BuildContext context, DocumentBlock block) {
    final textTheme = Theme.of(context).textTheme;
    final body = textTheme.bodyLarge?.copyWith(fontWeight: AppFont.regular);
    Widget line(TextStyle? style) => _Line(block.texts, style: style, onOpen: (href) => _open(context, href));
    Widget heading(double top, TextStyle? style) => Padding(
      key: _anchors[block.anchor],
      padding: EdgeInsets.only(top: top, bottom: AppSpace.s8),
      child: Semantics(header: true, child: line(style)),
    );
    return switch (block.kind) {
      BlockKind.title => heading(0, textTheme.headlineMedium),
      BlockKind.lead => line(body?.copyWith(color: context.colors.fgMuted)),
      BlockKind.heading => heading(AppSpace.s32, textTheme.titleLarge),
      BlockKind.subheading => heading(AppSpace.s16, textTheme.labelLarge),
      BlockKind.paragraph => Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s6),
        child: line(body),
      ),
      BlockKind.item => Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.s8,
          children: [
            Text(block.label, style: body),
            Expanded(child: line(body)),
          ],
        ),
      ),
      // 표는 좁은 화면에서 칸이 뭉개져 줄마다 열 이름과 값을 위아래로 적는다
      BlockKind.cell => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (block.isFirst)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpace.s12),
              child: Divider(),
            ),
          Text(block.label, style: textTheme.bodyMedium?.copyWith(color: context.colors.fgSubtle)),
          line(block.isFirst ? textTheme.titleLarge : body),
          const SizedBox(height: AppSpace.s8),
        ],
      ),
    };
  }
}

/// 굵은 글과 링크가 섞인 글.
class _Line extends StatefulWidget {
  const _Line(this.texts, {required this.style, required this.onOpen});

  final List<DocumentText> texts;
  final TextStyle? style;
  final ValueChanged<String> onOpen;

  @override
  State<_Line> createState() => _LineState();
}

class _LineState extends State<_Line> {
  late final _taps = {
    for (final text in widget.texts)
      if (text.href case final href?) text: TapGestureRecognizer()..onTap = () => widget.onOpen(href),
  };

  @override
  void dispose() {
    for (final tap in _taps.values) {
      tap.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        for (final text in widget.texts)
          TextSpan(
            text: keepWords(text.text),
            recognizer: _taps[text],
            style: TextStyle(
              fontWeight: text.isBold ? AppFont.bold : null,
              decoration: text.href == null ? null : TextDecoration.underline,
            ),
          ),
      ],
    ),
    style: widget.style,
  );
}
