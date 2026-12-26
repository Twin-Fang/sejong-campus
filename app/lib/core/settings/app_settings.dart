import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../theme/app_haptics.dart';

const _hapticsKey = 'haptics';
const _introKey = 'intro_seen';
// 새 기능을 메뉴에 올리면 숫자를 올려 안내가 다시 보이게 한다
const _newMenuKey = 'new_menu_3';
const _opinionGoodKey = 'opinion_good';
const _opinionImproveKey = 'opinion_improve';
const _lessonFieldsKey = 'lesson_fields';
const _feedFriendsKey = 'feed_friends_only';
const _storyFriendsKey = 'story_friends_only';
const _hiddenPopupsKey = 'hidden_popups';
const _usageStatsKey = 'usage_stats';
const _homeGuideKey = 'home_guide';

/// 시간표 칸에 과목명과 함께 보여 줄 수 있는 것.
enum LessonField { code, room, instructor }

/// 강의의견마다 맨 앞에 넣는 문구.
typedef OpinionPrefix = ({String good, String improve});

/// main에서 저장된 값을 읽어 넣는다.
final appSettingsProvider = Provider<AppSettings>((ref) => throw UnimplementedError('main에서 덮어쓴다'));

/// 이 기기에서 앱을 쓰는 방법. 로그인과 상관없이 기기에 남는다. 바뀌면 알린다.
class AppSettings extends ChangeNotifier {
  AppSettings._(
    this._introSeen, [
    this._opinionPrefix = (good: '', improve: ''),
    this._newMenu,
    this._lessonFields = const {LessonField.room},
    this._feedFriendsOnly = false,
    this._storyFriendsOnly = false,
    this._hiddenPopups = const {},
    this._usageStats = true,
    this._homeGuide = true,
  ]);

  static const _storage = FlutterSecureStorage();

  bool _introSeen;
  OpinionPrefix _opinionPrefix;
  Set<LessonField> _lessonFields;
  bool _feedFriendsOnly;
  bool _storyFriendsOnly;
  Set<String> _hiddenPopups;
  bool _usageStats;
  bool _homeGuide;

  // 메뉴의 새 기능 안내. 없으면 말풍선과 표시, 'closed'면 표시만, 'seen'이면 아무것도 없다
  String? _newMenu;

  bool get menuTip => _newMenu == null;
  bool get menuBadge => _newMenu != 'seen';

  bool get haptics => AppHaptics.enabled;

  /// 첫 소개를 봤는지. 한 번 보면 저절로는 다시 나오지 않는다.
  bool get introSeen => _introSeen;

  OpinionPrefix get opinionPrefix => _opinionPrefix;

  Set<LessonField> get lessonFields => _lessonFields;

  /// 마지막에 고른, 피드([story]면 스토리)를 친구에게만 보일지.
  bool friendsOnly({required bool story}) => story ? _storyFriendsOnly : _feedFriendsOnly;

  /// 다시 보지 않기로 한 팝업 공지인지.
  bool isPopupHidden(String id) => _hiddenPopups.contains(id);

  /// 본 화면을 이용 통계로 보낼지. 끄기 전에는 보낸다.
  bool get usageStats => _usageStats;

  /// 홈을 꾸밀 수 있다고 알릴지. 닫거나 꾸미러 가면 다시 나오지 않는다.
  bool get homeGuide => _homeGuide;

  static Future<AppSettings> load() async {
    try {
      final [
        haptics,
        intro,
        good,
        improve,
        newMenu,
        fields,
        feedFriends,
        storyFriends,
        hiddenPopups,
        usageStats,
        homeGuide,
      ] = await Future.wait([
        for (final key in const [
          _hapticsKey,
          _introKey,
          _opinionGoodKey,
          _opinionImproveKey,
          _newMenuKey,
          _lessonFieldsKey,
          _feedFriendsKey,
          _storyFriendsKey,
          _hiddenPopupsKey,
          _usageStatsKey,
          _homeGuideKey,
        ])
          _storage.read(key: key),
      ]);
      AppHaptics.enabled = haptics != 'false';
      return AppSettings._(
        intro == 'true',
        (good: good ?? '', improve: improve ?? ''),
        newMenu,
        {
          if (fields == null)
            LessonField.room
          else
            for (final field in LessonField.values)
              if (fields.split(',').contains(field.name)) field,
        },
        feedFriends == 'true',
        storyFriends == 'true',
        {...?hiddenPopups?.split(',')},
        usageStats != 'false',
        homeGuide != 'closed',
      );
    } catch (error) {
      debugPrint('앱 설정을 읽지 못함: ${error.runtimeType}');
      return AppSettings._(false);
    }
  }

  Future<void> setHaptics(bool enabled) {
    AppHaptics.enabled = enabled;
    return _save(_hapticsKey, '$enabled');
  }

  Future<void> finishIntro() async {
    // 설정에서 다시 본 때는 새 기능 안내를 그대로 둔다
    if (_introSeen) return;
    _introSeen = true;
    // 방금 소개를 본 새 설치에는 모든 기능이 새것이라 따로 알리지 않는다
    await seeNewMenu();
    await _save(_introKey, 'true');
  }

  Future<void> closeMenuTip() {
    _newMenu = 'closed';
    return _save(_newMenuKey, 'closed');
  }

  Future<void> closeHomeGuide() {
    _homeGuide = false;
    return _save(_homeGuideKey, 'closed');
  }

  Future<void> seeNewMenu() async {
    if (_newMenu == 'seen') return;
    _newMenu = 'seen';
    await _save(_newMenuKey, 'seen');
  }

  Future<void> setOpinionPrefix(OpinionPrefix prefix) async {
    _opinionPrefix = prefix;
    await _save(_opinionGoodKey, prefix.good);
    await _save(_opinionImproveKey, prefix.improve);
  }

  Future<void> setLessonField(LessonField field, {required bool shown}) async {
    _lessonFields = {
      for (final it in LessonField.values)
        if (it == field ? shown : _lessonFields.contains(it)) it,
    };
    await _save(_lessonFieldsKey, _lessonFields.map((it) => it.name).join(','));
  }

  Future<void> setFriendsOnly(bool friendsOnly, {required bool story}) {
    story ? _storyFriendsOnly = friendsOnly : _feedFriendsOnly = friendsOnly;
    return _save(story ? _storyFriendsKey : _feedFriendsKey, '$friendsOnly');
  }

  Future<void> hidePopup(String id) {
    _hiddenPopups = {..._hiddenPopups, id};
    return _save(_hiddenPopupsKey, _hiddenPopups.join(','));
  }

  Future<void> setUsageStats(bool enabled) {
    _usageStats = enabled;
    return _save(_usageStatsKey, '$enabled');
  }

  // 저장하지 못해도 앱을 켜 둔 동안에는 바꾼 대로 쓴다
  Future<void> _save(String key, String value) async {
    notifyListeners();
    try {
      await _storage.write(key: key, value: value);
    } catch (error) {
      debugPrint('앱 설정을 저장하지 못함: ${error.runtimeType}');
    }
  }
}
