import 'package:flutter/material.dart';

import '../../../../core/theme/app_size.dart';
import '../../../../core/widgets/app_svg.dart';
import '../../domain/entities/notice_category.dart';

// 색을 빼는 행렬(Rec. 709 밝기)
const _gray = ColorFilter.matrix([
  .2126,
  .7152,
  .0722,
  0,
  0,
  .2126,
  .7152,
  .0722,
  0,
  0,
  .2126,
  .7152,
  .0722,
  0,
  0,
  0,
  0,
  0,
  1,
  0,
]);

/// 분류의 색 아이콘. 고를 수 있는데 고르지 않은 것([isOn]이 false)은 흑백으로 옅게 그린다. 웹의 public/icons/category와 같은 그림이다.
class CategoryIcon extends StatelessWidget {
  const CategoryIcon(this.category, {super.key, this.size = AppSize.menuIcon, this.isOn = true});

  final NoticeCategory category;
  final double size;
  final bool isOn;

  @override
  Widget build(BuildContext context) {
    final art = AppSvg('assets/icons/category/${category.name}.svg', height: size);
    return isOn
        ? art
        : Opacity(
            opacity: .45,
            child: ColorFiltered(colorFilter: _gray, child: art),
          );
  }
}
