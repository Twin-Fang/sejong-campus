import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show PlatformViewHitTestBehavior;
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../domain/entities/place.dart';
import '../../domain/entities/shop.dart';
import '../shop_labels.dart';

const _viewType = 'sejongcampus/kakao_map';
const _channel = MethodChannel(_viewType);
const _height = 200.0;

// 카카오맵의 확대 단계. 가게 둘레의 골목이 보인다
const _level = 17;

const _plusPath = 'M12 6v12M6 12h12';
const _minusPath = 'M6 12h12';

/// 카카오맵에 가게 하나를 찍는다. 앱에 카카오맵의 키가 없거나 지도를 지원하지 않는 기기면 자리도 없다.
class ShopMap extends StatefulWidget {
  const ShopMap({super.key, required this.place, required this.kind, required this.hasDeal});

  final Place place;
  final ShopKind kind;
  final bool hasDeal;

  @override
  State<ShopMap> createState() => _ShopMapState();
}

class _ShopMapState extends State<ShopMap> {
  Uint8List? _pin;
  MethodChannel? _view;
  bool _failed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // iOS의 SDK는 화면의 배율과 관계없이 그림을 @2x로 보고 키운다
    final isIos = defaultTargetPlatform == TargetPlatform.iOS;
    if (_pin == null) _prepare(isIos ? 2 : MediaQuery.devicePixelRatioOf(context));
  }

  Future<void> _prepare(double ratio) async {
    if (await _channel.invokeMethod<bool>('isAvailable') != true || !mounted) return;
    final pin = await _drawPin(widget.place.name, widget.kind, hasDeal: widget.hasDeal, ratio: ratio);
    if (mounted) setState(() => _pin = pin);
  }

  void _onCreated(int id) => _view = MethodChannel('$_viewType/$id')
    ..setMethodCallHandler((call) async {
      if (call.method == 'failed' && mounted) setState(() => _failed = true);
    });

  @override
  void dispose() {
    _view?.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pin = _pin;
    if (pin == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s20, AppSpace.s20, 0),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.r4),
        child: Container(
          constraints: BoxConstraints(
            minHeight: _failed ? 120 : _height,
            maxHeight: _failed ? double.infinity : _height,
          ),
          color: context.colors.bgNeutralWeak,
          child: _failed ? _message(context) : _map(pin),
        ),
      ),
    );
  }

  Widget _message(BuildContext context) => Semantics(
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.all(AppSpace.s20),
      child: Center(
        child: Text(
          keepWords('지금은 지도를 불러오지 못했어요. 카카오맵에서 볼 수 있어요.'),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ),
    ),
  );

  Widget _map(Uint8List pin) {
    final params = {
      'latitude': widget.place.latitude,
      'longitude': widget.place.longitude,
      'level': _level,
      'pin': pin,
    };
    // 지도 위에서 끄는 것은 지도가 갖는다. 화면은 지도 밖을 끌어 넘긴다
    final gestures = {const Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new)};
    return Stack(
      children: [
        Positioned.fill(
          child: Semantics(
            label: '${widget.place.name}의 위치를 찍은 지도',
            child: ExcludeSemantics(
              child: defaultTargetPlatform == TargetPlatform.iOS
                  ? UiKitView(
                      viewType: _viewType,
                      creationParams: params,
                      creationParamsCodec: const StandardMessageCodec(),
                      gestureRecognizers: gestures,
                      onPlatformViewCreated: _onCreated,
                    )
                  : _AndroidMap(params: params, gestures: gestures, onCreated: _onCreated),
            ),
          ),
        ),
        Positioned(top: AppSpace.s8, right: AppSpace.s8, child: _zoom()),
      ],
    );
  }

  Widget _zoom() => Material(
    color: context.colors.bgFloating,
    elevation: 2,
    borderRadius: BorderRadius.circular(AppRadius.r3),
    clipBehavior: Clip.antiAlias,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: '크게 보기',
          onPressed: () => _view?.invokeMethod<void>('zoomIn'),
          icon: const LineIcon(_plusPath, size: 20),
        ),
        Container(width: 44, height: 1, color: context.colors.strokeWeak),
        IconButton(
          tooltip: '작게 보기',
          onPressed: () => _view?.invokeMethod<void>('zoomOut'),
          icon: const LineIcon(_minusPath, size: 20),
        ),
      ],
    ),
  );
}

/// SDK가 SurfaceView에 그려서 기본 방식(AndroidView)으로는 앱을 나갔다 오면 까맣게 남는다. 안드로이드의 뷰를 그대로 얹는다.
class _AndroidMap extends StatelessWidget {
  const _AndroidMap({required this.params, required this.gestures, required this.onCreated});

  final Map<String, Object> params;
  final Set<Factory<OneSequenceGestureRecognizer>> gestures;
  final PlatformViewCreatedCallback onCreated;

  @override
  Widget build(BuildContext context) {
    // 다른 화면에 가려진 채로 앱을 나갔다 오면(사진 고르기) 지도만 맨 위에 나타난다. 가려진 동안에는 걷고, 돌아오면 다시 그린다
    if (!TickerMode.valuesOf(context).enabled) return const SizedBox.expand();
    return PlatformViewLink(
      viewType: _viewType,
      surfaceFactory: (_, controller) => AndroidViewSurface(
        controller: controller as AndroidViewController,
        gestureRecognizers: gestures,
        hitTestBehavior: PlatformViewHitTestBehavior.opaque,
      ),
      onCreatePlatformView: (link) =>
          PlatformViewsService.initExpensiveAndroidView(
              id: link.id,
              viewType: _viewType,
              layoutDirection: TextDirection.ltr,
              creationParams: params,
              creationParamsCodec: const StandardMessageCodec(),
              onFocus: () => link.onFocusChanged(true),
            )
            ..addOnPlatformViewCreatedListener(link.onPlatformViewCreated)
            ..addOnPlatformViewCreatedListener(onCreated)
            ..create(),
    );
  }
}

/// 이름표와 물방울 모양의 핀을 그린다. 아래 끝이 가게의 자리다. 두 휴대폰에서 같은 모양이 되게 여기에서 그려 지도에 준다.
Future<Uint8List> _drawPin(String name, ShopKind kind, {required bool hasDeal, required double ratio}) async {
  const drop = 34.0, gap = 6.0, tail = 7.0, side = 9.0, maxName = 200.0;
  final color = hasDeal ? AppColors.light.fgBrand : AppColors.light.fgNeutral;
  final label = TextPainter(
    text: TextSpan(
      text: name,
      style: const TextStyle(fontSize: AppFont.s13, height: 1.46, fontWeight: AppFont.bold, color: AppColors.onSolid),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
    ellipsis: '…',
  )..layout(maxWidth: maxName);
  final tag = Size(label.width + side * 2, label.height + 6);
  final size = Size(tag.width < drop ? drop : tag.width, tag.height + gap + drop + tail);
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(ratio);
  final paint = Paint()..color = color;
  canvas.drawRRect(
    RRect.fromRectAndRadius(Offset((size.width - tag.width) / 2, 0) & tag, Radius.circular(tag.height / 2)),
    paint,
  );
  label
    ..paint(canvas, Offset((size.width - label.width) / 2, 3))
    ..dispose();
  // 왼쪽 아래만 뾰족한 동그라미를 45도 돌리면 끝이 아래를 본다
  canvas
    ..save()
    ..translate(size.width / 2, tag.height + gap + drop / 2)
    ..save()
    ..rotate(-0.785398);
  const half = Radius.circular(drop / 2);
  canvas
    ..drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromCenter(center: Offset.zero, width: drop, height: drop),
        topLeft: half,
        topRight: half,
        bottomRight: half,
        bottomLeft: const Radius.circular(4),
      ),
      paint,
    )
    ..restore();
  const icon = 18.0;
  final picture = await vg.loadPicture(
    SvgStringLoader(
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#fff" stroke-width="2" '
      'stroke-linecap="round" stroke-linejoin="round"><path d="${kind.icon}"/></svg>',
    ),
    null,
  );
  canvas
    ..translate(-icon / 2, -icon / 2)
    ..scale(icon / 24)
    ..drawPicture(picture.picture)
    ..restore();
  final drawing = recorder.endRecording();
  final image = await drawing.toImage((size.width * ratio).ceil(), (size.height * ratio).ceil());
  drawing.dispose();
  picture.picture.dispose();
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return bytes!.buffer.asUint8List();
}
