import 'package:flutter/material.dart';

import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';

const clubBellPath = 'M6.500 16.500V11a5.500 5.500 0 0 1 11 0v5.500l1.500 1.500H5ZM10.500 20.500h3';
const clubCalendarPath =
    'M6 6h12a1.500 1.500 0 0 1 1.500 1.500v10A1.500 1.500 0 0 1 18 19H6a1.500 1.500 0 0 1-1.500-1.500v-10'
    'A1.500 1.500 0 0 1 6 6ZM8.500 4v4M15.500 4v4M4.500 11h15';
const clubBarsPath = 'M6 19v-6M12 19V5M18 19V9';
const clubPeoplePath =
    'M9 5a3 3 0 1 0 0 6a3 3 0 1 0 0-6M3.500 19a5.500 5.500 0 0 1 11 0M15.500 5.400a3 3 0 0 1 0 5.200'
    'M17 14.200a5.500 5.500 0 0 1 3.500 4.800';
const clubLinkPath =
    'M10 14a4 4 0 0 0 5.700 0l3-3A4 4 0 0 0 13 5.300l-1.200 1.200M14 10a4 4 0 0 0-5.700 0l-3 3A4 4 0 0 0 11 18.700l1.200-1.200';
const clubChatPath = 'M5 5h14a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1h-8l-5 3v-3H5a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1Z';

/// 아이콘 메뉴 한 줄. [count]가 0보다 크면 아이콘 위에 숫자를 붙인다.
class ClubQuickMenu extends StatelessWidget {
  const ClubQuickMenu(this.items, {super.key});

  final List<({String icon, String label, int count, VoidCallback onTap})> items;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpace.s12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final it in items)
          Expanded(
            child: Semantics(
              button: true,
              child: InkWell(
                onTap: it.onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpace.s10),
                  child: Column(
                    spacing: AppSpace.s6,
                    children: [
                      Badge.count(count: it.count, isLabelVisible: it.count > 0, child: LineIcon(it.icon)),
                      Text(
                        it.label,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: AppFont.bold),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
