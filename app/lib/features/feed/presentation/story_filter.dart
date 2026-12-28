import 'dart:ui';

/// 사진에만 입히는 색. 값은 새 빨강, 초록, 파랑의 줄이고 한 줄은 원래의 빨강, 초록, 파랑에 곱할 값과 더할 값이다.
/// 웹의 web/lib/story.ts와 같다.
enum StoryFilter {
  none('원본', null),
  clear('선명', [1.296, -.16, -.016, -11.3, -.048, 1.184, -.016, -11.3, -.048, -.16, 1.328, -11.3]),
  warm('따뜻', [1.148, -.062, -.006, 6, -.017, 1.033, -.006, 2, -.015, -.05, .945, 0]),
  cool('시원', [.934, -.013, -.001, 0, -.004, 1.006, -.001, 2, -.005, -.016, 1.12, 8]),
  faded('빛바램', [.643, .143, .014, 39.5, .043, .743, .014, 39.5, .043, .143, .614, 39.5]),
  sunset('노을', [1.176, 0, 0, 4.9, 0, .987, 0, -6, 0, 0, .903, .5]),
  dawn('새벽', [.698, .118, .012, 13.2, .037, .816, .012, 13.6, .044, .147, .839, 29.4]),
  sepia('세피아', [.545, .577, .142, 0, .262, .765, .126, 0, .204, .401, .348, 0]),
  mono('흑백', [.213, .715, .072, 0, .213, .715, .072, 0, .213, .715, .072, 0]),
  noir('진한 흑백', [.298, 1.001, .101, -57, .298, 1.001, .101, -57, .298, 1.001, .101, -57]);

  const StoryFilter(this.label, this._rows);

  final String label;
  final List<double>? _rows;

  ColorFilter? get color => switch (_rows) {
    null => null,
    final rows => ColorFilter.matrix([
      for (var row = 0; row < 12; row += 4) ...[...rows.sublist(row, row + 3), 0, rows[row + 3]],
      ...const [0, 0, 0, 1, 0],
    ]),
  };

  Color tint(Color color) {
    final rows = _rows;
    if (rows == null) return color;
    double part(int row) =>
        (rows[row] * color.r + rows[row + 1] * color.g + rows[row + 2] * color.b + rows[row + 3] / 255).clamp(0, 1);
    return Color.from(alpha: 1, red: part(0), green: part(4), blue: part(8));
  }
}
