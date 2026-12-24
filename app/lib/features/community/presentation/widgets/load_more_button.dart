import 'package:flutter/material.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../community_labels.dart';

/// 목록 끝의 "더 보기". 받는 동안에는 눌리지 않는다.
class LoadMoreButton extends StatefulWidget {
  const LoadMoreButton({super.key, required this.label, required this.onLoad});

  final String label;
  final Future<void> Function() onLoad;

  @override
  State<LoadMoreButton> createState() => _LoadMoreButtonState();
}

class _LoadMoreButtonState extends State<LoadMoreButton> {
  bool _busy = false;

  Future<void> _load() async {
    setState(() => _busy = true);
    await attempt(context, widget.onLoad);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s20),
      child: Center(
        child: AppButton(label: widget.label, neutral: true, compact: true, onPressed: _busy ? null : _load),
      ),
    );
  }
}
