/// 학생이 직접 꾸미는 프로필. 넣지 않은 링크는 없고, [published]가 참일 때만 다른 학생에게 보인다.
class Introduction {
  const Introduction({this.headline = '', this.about = '', this.links = const {}, this.published = false});

  static const headlineMax = 60;
  static const aboutMax = 500;

  final String headline;
  final String about;
  final Map<ProfileLink, String> links;
  final bool published;
}

/// 프로필에 거는 링크. 이름(name)이 서버의 필드 이름이고, 순서가 화면의 순서다.
enum ProfileLink {
  github(
    label: 'GitHub',
    placeholder: '아이디나 주소',
    error: 'GitHub 아이디나 프로필 주소를 적어 주세요.',
    base: 'https://github.com/',
    address: r'^(?:https?://)?(?:www\.)?github\.com/([^/?#]+)',
    id: r'^[A-Za-z0-9-]{1,39}$',
  ),
  instagram(
    label: 'Instagram',
    placeholder: '아이디나 주소',
    error: 'Instagram 아이디나 프로필 주소를 적어 주세요.',
    base: 'https://www.instagram.com/',
    address: r'^(?:https?://)?(?:www\.)?instagram\.com/([^/?#]+)',
    id: r'^[A-Za-z0-9._]{1,30}$',
  ),
  linkedin(
    label: 'LinkedIn',
    placeholder: 'linkedin.com/in/ 뒤의 이름이나 주소',
    error: 'LinkedIn 프로필 주소를 적어 주세요.',
    base: 'https://www.linkedin.com/in/',
    address: r'^(?:https?://)?(?:[a-z]+\.)?linkedin\.com/in/([^/?#]+)',
    id: r'^[^\s/?#:@.]{1,200}$',
  ),
  website(label: '웹사이트', placeholder: 'https://', error: 'https로 시작하는 웹사이트 주소를 적어 주세요.');

  const ProfileLink({
    required this.label,
    required this.placeholder,
    required this.error,
    this.base = '',
    this.address = '',
    this.id = '',
  });

  final String label;
  final String placeholder;
  final String error;

  /// 아이디 앞에 붙는 주소, 주소에서 아이디를 꺼내는 모양, 아이디의 모양. 웹사이트에는 없다.
  final String base;
  final String address;
  final String id;

  /// 아이디나 주소를 저장할 주소로 바꾼다. 비었으면 빈 글, 알아볼 수 없으면 null이다.
  /// 서버(Introduction)와 웹(lib/introduction.ts)이 받는 모양과 같아야 한다.
  String? toUrl(String input) {
    final text = input.trim();
    if (text.isEmpty) return '';
    if (this == website) return _websiteUrl(text);
    final found =
        RegExp(address, caseSensitive: false).firstMatch(text)?.group(1) ?? text.replaceFirst(RegExp('^@'), '');
    return RegExp(id).hasMatch(found) ? '$base$found' : null;
  }

  static String? _websiteUrl(String text) {
    final uri = Uri.tryParse(text.contains('://') ? text : 'https://$text');
    if (uri == null || !uri.isScheme('https') || !uri.host.contains('.') || uri.userInfo.isNotEmpty) return null;
    final url = uri.toString();
    return url.length <= 300 ? url : null;
  }
}
