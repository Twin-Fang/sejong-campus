import 'package:flutter/material.dart';

import '../../../timetable/domain/entities/timetable.dart';
import 'school_colors.dart';
import 'school_parts.dart';

const _pickedKind = '관심과목검색';
const _kinds = [
  '-선택-',
  _pickedKind,
  '주전공강좌 검색',
  '복수전공강좌 검색',
  '부전공강좌 검색',
  '학수번호 검색',
  '교과목명 검색',
  '강의교수 검색',
  '학석사연계강좌 검색',
  '타학과강좌 검색',
  '연계전공 검색',
];

/// 검색 조건. 검색구분은 학교 화면처럼 펼쳐지지만 연습은 늘 관심과목으로 한다.
class SearchBox extends StatefulWidget {
  const SearchBox({
    super.key,
    required this.term,
    required this.kindsOpen,
    required this.onKinds,
    required this.onSearch,
  });

  final Term term;
  final bool kindsOpen;
  final ValueChanged<bool> onKinds;
  final VoidCallback onSearch;

  @override
  State<SearchBox> createState() => _SearchBoxState();
}

class _SearchBoxState extends State<SearchBox> {
  final _link = LayerLink();
  final _list = OverlayPortalController();

  @override
  void didUpdateWidget(SearchBox old) {
    super.didUpdateWidget(old);
    if (widget.kindsOpen == old.kindsOpen) return;
    // 그리는 도중에는 겹쳐 띄우는 목록을 켜고 끌 수 없다
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.kindsOpen ? _list.show() : _list.hide();
    });
  }

  @override
  Widget build(BuildContext context) {
    final label = schoolText.copyWith(fontSize: 12.5);
    final labelWidth = MediaQuery.textScalerOf(context).scale(58);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 8),
      decoration: BoxDecoration(border: Border.all(color: SchoolColors.frame)),
      child: Column(
        spacing: 6,
        children: [
          Row(
            spacing: 6,
            children: [
              SizedBox(
                width: labelWidth,
                child: Text('년도/학기', style: label),
              ),
              Expanded(child: _field('${widget.term.year} / ${widget.term.name}', locked: true)),
            ],
          ),
          Row(
            spacing: 6,
            children: [
              SizedBox(
                width: labelWidth,
                child: Text('검색구분', style: label),
              ),
              Expanded(child: _kindField()),
              SchoolButton('검색', kind: SchoolButtonKind.search, width: 84, fontSize: 15, onPressed: widget.onSearch),
            ],
          ),
        ],
      ),
    );
  }

  Widget _kindField() => TapRegion(
    groupId: _link,
    onTapOutside: widget.kindsOpen ? (_) => widget.onKinds(false) : null,
    child: LayoutBuilder(
      builder: (_, space) => CompositedTransformTarget(
        link: _link,
        child: OverlayPortal(
          controller: _list,
          overlayChildBuilder: (_) => _kindList(space.maxWidth),
          child: Semantics(
            button: true,
            expanded: widget.kindsOpen,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => widget.onKinds(!widget.kindsOpen),
              child: _field(_pickedKind),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _kindList(double width) => Align(
    alignment: Alignment.topLeft,
    child: CompositedTransformFollower(
      link: _link,
      targetAnchor: Alignment.bottomLeft,
      child: TapRegion(
        groupId: _link,
        child: Container(
          width: width,
          decoration: BoxDecoration(
            color: SchoolColors.background,
            border: Border.all(color: SchoolColors.emptyLine),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final kind in _kinds)
                  InkWell(
                    onTap: () => widget.onKinds(false),
                    splashFactory: NoSplash.splashFactory,
                    highlightColor: SchoolColors.optionPressed,
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 34),
                      padding: const EdgeInsets.symmetric(horizontal: 9),
                      alignment: Alignment.centerLeft,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          kind,
                          style: kind == _pickedKind
                              ? schoolText.copyWith(color: SchoolColors.optionPicked)
                              : schoolText,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _field(String value, {bool locked = false}) => RequiredCorner(
    color: locked ? SchoolColors.lockedLine : SchoolColors.required,
    child: Container(
      height: locked ? 32 : 44,
      padding: const EdgeInsets.only(left: 10, right: 7),
      decoration: BoxDecoration(
        color: locked ? SchoolColors.locked : SchoolColors.background,
        border: Border.all(color: locked ? SchoolColors.lockedLine : SchoolColors.fieldLine),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: schoolText.copyWith(
                fontSize: 12.5,
                color: locked ? SchoolColors.disabledText : SchoolColors.fieldText,
              ),
            ),
          ),
          const DropArrow(),
        ],
      ),
    ),
  );
}
