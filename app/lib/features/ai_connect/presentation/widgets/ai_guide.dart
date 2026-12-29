import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/links/open_link.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_line_tabs.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../game/presentation/widgets/game_parts.dart';

/// 학생이 AI 앱에 넣는 주소.
const _address = '$apiBaseUrl/mcp';
const _claudeConnectors = 'https://claude.ai/customize/connectors';
const _personPath = 'M12 5a3.5 3.5 0 1 0 0 7a3.5 3.5 0 1 0 0-7M5 20a7 7 0 0 1 14 0';
const _allow = '세종캠퍼스가 열리면 할 수 있는 일을 확인하고 허용해 주세요.';

/// 연결할 앱과 순서. 글은 웹(web/components/ai/AiSection.tsx)과 같게 고친다.
enum _App {
  claude('Claude', '무료 요금제에서는 직접 더하는 연결을 1개까지 쓸 수 있어요. Team과 Enterprise에서는 관리하는 사람이 먼저 더해야 해요.', [
    ('Claude에서 새 연결을 더해요', '커넥터 화면에서 Add, Add custom connector를 차례로 눌러요.'),
    ('복사한 주소를 넣어요', 'Continue와 Add를 차례로 눌러요.'),
    ('Connect를 누르고 허용해요', _allow),
  ]),
  chatGpt('ChatGPT', '컴퓨터의 ChatGPT 웹에서 연결해요. 요금제에 따라 연결할 수 없을 수 있어요.', [
    ('ChatGPT 웹에서 새 연결을 더해요', 'Plugins에서 +를 누르고 Add custom MCP server를 골라요.'),
    ('이름과 주소를 넣어요', '이름은 세종캠퍼스, Connection에는 복사한 주소를 넣어요. 안내를 읽고 Create as a plugin을 눌러요.'),
    ('세종캠퍼스에서 허용해요', '대화할 때는 @를 적고 세종캠퍼스를 골라요.'),
  ]),
  other('다른 앱', '주소로 MCP 서버를 더할 수 있는 앱에서 쓸 수 있어요.', [
    ('쓰는 앱에서 새 연결을 더해요', '설정에서 MCP 서버를 더하는 곳을 찾아 주소를 넣어요.'),
    ('세종캠퍼스에서 허용해요', _allow),
  ]);

  const _App(this.label, this.about, this.steps);

  final String label;
  final String about;
  final List<(String, String)> steps;
}

/// 글을 복사하고 [done]을 알린다.
Future<void> copyText(BuildContext context, String text, String done) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) showNotice(context, done);
}

/// 쓰는 AI 앱을 고르면 그 앱에서 연결하는 순서를 보인다.
class AiGuide extends StatefulWidget {
  const AiGuide({super.key});

  @override
  State<AiGuide> createState() => _AiGuideState();
}

class _AiGuideState extends State<AiGuide> {
  var _app = _App.claude;

  Future<void> _openClaude() async {
    // 앱 위에 뜨는 브라우저에는 학생의 Claude 로그인이 없을 수 있다
    if (await openOutsideApp(_claudeConnectors) || !mounted) return;
    showErrorNotice(context, '지금은 열지 못했어요. 잠시 뒤 다시 시도해 주세요.');
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const RoomStrip(icon: _personPath, text: '연결할 때 브라우저에서 세종캠퍼스에 한 번 더 로그인해요', isLive: false),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppLineTabs(
              options: [for (final app in _App.values) (app, app.label)],
              selected: _app,
              onSelect: (app) => setState(() => _app = app),
            ),
            const SizedBox(height: AppSpace.s12),
            GameHint(_app.about),
            const _Step(number: 1, title: '연결 주소를 복사해요', child: _AddressBox()),
            for (final (index, (title, detail)) in _app.steps.indexed) ...[
              const Divider(),
              _Step(
                number: index + 2,
                title: title,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GameHint(detail),
                    if (_app == _App.claude && index == 0)
                      AppLinkButton(label: 'Claude 커넥터 화면 열기', arrow: true, onPressed: _openClaude),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    ],
  );
}

class _Step extends StatelessWidget {
  const _Step({required this.number, required this.title, required this.child});

  final int number;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.s12,
        children: [
          Container(
            width: 28,
            height: 28,
            padding: const EdgeInsets.all(AppSpace.s4),
            decoration: ShapeDecoration(color: context.colors.bgNeutralWeak, shape: const CircleBorder()),
            child: FittedBox(child: Text('$number', style: style)),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s4,
              children: [
                Text(keepWords(title), style: style),
                child,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AddressBox extends StatelessWidget {
  const _AddressBox();

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: AppSpace.s4),
    padding: const EdgeInsets.all(AppSpace.s12),
    decoration: BoxDecoration(color: context.colors.bgNeutralWeak, borderRadius: BorderRadius.circular(AppRadius.r3)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s10,
      children: [
        Text(_address, style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: AppFont.s15)),
        AppButton(label: '복사하기', compact: true, onPressed: () => copyText(context, _address, '연결 주소를 복사했어요')),
      ],
    ),
  );
}
