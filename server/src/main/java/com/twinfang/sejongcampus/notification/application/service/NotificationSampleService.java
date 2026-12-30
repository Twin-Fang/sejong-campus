package com.twinfang.sejongcampus.notification.application.service;

import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.notification.application.dto.response.NotificationSampleResponse;
import com.twinfang.sejongcampus.notification.core.NotificationDomain;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import com.twinfang.sejongcampus.notification.infrastructure.repository.NotificationSampleRepository;
import com.twinfang.sejongcampus.notification.infrastructure.repository.NotificationSampleRepository.SampleNotice;
import com.twinfang.sejongcampus.notification.infrastructure.repository.NotificationSampleRepository.SampleTarget;
import java.util.Arrays;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

/** 관리자가 시험으로 보낼 알림의 문구와 열 화면. 종류를 더하면 여기에도 더해야 컴파일된다 */
@Service
@RequiredArgsConstructor
public class NotificationSampleService {

  /** 보낼 때 출석이 끝나는 시각으로 바뀐다 */
  static final String ATTEND_UNTIL = "{attendUntil}";

  private final NotificationSampleRepository sampleRepository;

  private record Sample(String title, String body, String path) {
  }

  private record Targets(Map<String, SampleNotice> notices, Optional<SampleTarget> post, Optional<SampleTarget> item,
      Optional<SampleTarget> room, Optional<SampleTarget> club, Optional<UUID> feedPost) {
  }

  public List<NotificationSampleResponse> getSamples(UUID memberId) {
    Targets targets = new Targets(
        sampleRepository.findNotices().stream().collect(Collectors.toMap(SampleNotice::category, Function.identity())),
        sampleRepository.findPost(), sampleRepository.findMarketItem(), sampleRepository.findChatRoom(memberId), sampleRepository.findClub(memberId),
        sampleRepository.findFeedPost(memberId));
    // 조건에 맞는 것만 받을지 고르는 설정이라 따로 가는 알림이 없다
    Stream<NotificationSampleResponse> kinds = Arrays.stream(NotificationKind.values()).filter(kind -> kind != NotificationKind.ELIGIBLE_ONLY)
        .map(kind -> {
          Sample sample = toSample(kind, targets);
          return new NotificationSampleResponse(kind.name(), kind.getDomain(), kind.getLabel(), sample.title(), sample.body(), sample.path());
        });
    // 문의 답변은 끌 수 없어 종류에 없다
    NotificationSampleResponse inquiry = new NotificationSampleResponse("INQUIRY_ANSWER", NotificationDomain.SERVICE, "문의 답변",
        "문의에 답변이 왔어요", "알려 주신 내용을 고쳤어요.",
        sampleRepository.findInquiry(memberId).map(id -> "/me/inquiries/" + id).orElse("/me/inquiries"));
    return Stream.concat(kinds, Stream.of(inquiry)).toList();
  }

  private Sample toSample(NotificationKind kind, Targets targets) {
    return switch (kind) {
      case SAVED_DEADLINE_3_DAYS -> notice("3일 뒤 마감돼요", "", Interest.SCHOLARSHIP, targets);
      case SAVED_DEADLINE_1_DAY -> notice("내일 마감돼요", "", Interest.SCHOLARSHIP, targets);
      case SAVED_DEADLINE_CHANGED -> notice("저장한 공지의 마감일이 바뀌었어요", "12월 31일까지예요. ", Interest.SCHOLARSHIP, targets);
      case NOTICE_ACADEMIC, NOTICE_SCHOLARSHIP, NOTICE_EXTRACURRICULAR, NOTICE_EXCHANGE, NOTICE_INTERNSHIP, NOTICE_RESEARCH,
          NOTICE_CLUB, NOTICE_STARTUP, NOTICE_EDUCATION, NOTICE_GENERAL, NOTICE_CONTEST, NOTICE_ACTIVITY ->
          notice(kind.getLabel() + " 공지가 새로 올라왔어요", "", kind.getInterest(), targets);
      case KEYWORD -> notice("내 키워드 공지가 새로 올라왔어요", "", Interest.GENERAL, targets);
      case ELIGIBLE_ONLY -> throw new IllegalArgumentException("따로 보내는 알림이 없는 종류입니다: " + kind);
      case EXTERNAL_CONTEST -> notice("나에게 맞는 공모전이 새로 올라왔어요", "", Interest.CONTEST, targets);
      case EXTERNAL_ACTIVITY -> notice("나에게 맞는 대외활동이 새로 올라왔어요", "", Interest.ACTIVITY, targets);
      case COURSE_REGISTRATION -> new Sample("수강신청, 내일 시작해요", "2월 10일부터 2월 14일까지예요.", null);
      case TUITION -> new Sample("1학기 등록, 내일 시작해요", "2월 20일부터 2월 25일까지예요.", null);
      case LEAVE_AND_RETURN -> new Sample("휴학·복학 신청, 오늘 시작해요", "2월 1일부터 2월 28일까지예요.", null);
      case GRADE -> new Sample("성적 열람, 오늘 시작해요", "12월 26일부터 12월 30일까지예요.", null);
      case CLASS_START -> new Sample("10분 뒤 자료구조 수업이 시작돼요", "센B201에서 09:00에 시작해요. 출석 체크를 잊지 마세요.",
          "/timetable?attendUntil=" + ATTEND_UNTIL);
      case CLASSROOM_PERMIT -> new Sample("오늘은 사용허가서를 꼭 가져가 주세요", "군자관 106호 · 13:00~15:00", "/classrooms/reservations");
      case UPCOMING_NOTICE -> notice("곧 올라올 수 있는 공지예요", "", Interest.ACADEMIC, targets);
      case COURSE_NOTICE -> new Sample("자료구조에 새 공지가 올라왔어요", "기말고사 범위와 시험장 안내", "/courses");
      case COURSE_MATERIAL -> new Sample("자료구조에 새 자료가 올라왔어요", "13주차 강의자료", "/courses");
      case COURSE_ASSIGNMENT -> new Sample("내일까지 낼 과제가 있어요", "자료구조 · 연습문제 5 · 12월 6일 (일) 23:59까지", "/courses");
      case COURSE_VIDEO -> new Sample("내일까지 볼 영상이 2개 있어요", "자료구조 · 12월 6일 (일) 23:59까지", "/courses");
      case COMMUNITY_COMMENT -> target("익명 님이 내 글에 댓글을 남겼어요", targets.post(), "/community");
      case COMMUNITY_REPLY -> target("익명 님이 내 댓글에 답글을 남겼어요", targets.post(), "/community");
      case FEED_LIKE -> new Sample("세종이 님 외 2명이 내 사진을 좋아해요", "사진을 열어 확인해 보세요.", feedPath(targets));
      case FEED_COMMENT -> new Sample("세종이 님이 내 사진에 댓글을 남겼어요", "사진을 열어 확인해 보세요.", feedPath(targets));
      case FEED_REPLY -> new Sample("세종이 님이 내 댓글에 답글을 남겼어요", "사진을 열어 확인해 보세요.", feedPath(targets));
      case STORY_MENTION -> new Sample("세종이 님이 스토리에서 나를 언급했어요", "사진을 열어 확인해 보세요.", "/community/feed");
      case STORY_ANSWER -> new Sample("세종이 님 외 2명이 내 설문에 답했어요", "사진을 열어 확인해 보세요.", "/community/feed");
      case OFFICIAL_POST -> new Sample("총학생회에 새 글이 올라왔어요", "사진을 열어 확인해 보세요.", "/community/feed");
      case OFFICIAL_ACCOUNT -> new Sample("총학생회 운영자가 됐어요", "글과 스토리를 단체 이름으로 올릴 수 있어요. 원하지 않으면 그만둘 수 있어요.",
          "/community/accounts");
      case GATHER_UPDATE -> new Sample("함께할 학생이 들어왔어요", "학생회관에서 점심 먹어요", "/community/gather");
      case GATHER_SOON -> new Sample("15:10에 택시가 떠나요", "세종대 정문 → 동서울터미널 · 정문 앞 버스 정류장", "/community/gather");
      case MARKET_UPDATE -> target("심부름에 지원한 학생이 있어요", targets.item(), "/market");
      case CHAT_MESSAGE -> new Sample("세종이 님이 메시지를 보냈어요", targets.room().map(SampleTarget::title).orElse("채팅방 이름"),
          targets.room().map(room -> "/chat/" + room.id()).orElse(null));
      case TEAM_INVITED -> new Sample("세종이 님이 팀 채팅방에 불렀어요", targets.room().map(SampleTarget::title).orElse("채팅방 이름"),
          targets.room().map(room -> "/chat/" + room.id()).orElse(null));
      case CLUB_RECRUIT_START -> new Sample(clubName(targets) + " 모집이 오늘 시작했어요", "동아리에서 지원 방법을 확인해 보세요.", "/clubs/mine");
      case CLUB_RECRUIT_3_DAYS -> new Sample(clubName(targets) + " 모집이 3일 뒤 마감돼요", "동아리에서 지원 방법을 확인해 보세요.", "/clubs/mine");
      case CLUB_RECRUIT_TODAY -> new Sample(clubName(targets) + " 모집이 오늘 마감돼요", "동아리에서 지원 방법을 확인해 보세요.", "/clubs/mine");
      case CLUB_RECRUIT_RESULT -> new Sample(clubName(targets) + " 지원 결과가 나왔어요", "지원서를 열어 확인해 보세요.", clubPath(targets));
      case CLUB_INTERVIEW -> new Sample(clubName(targets) + " 면접 시간이 정해졌어요", "1월 12일 (화) 18:40 · 학생회관", clubPath(targets));
      case CLUB_RECRUIT_APPLIED -> new Sample(clubName(targets) + "에 새 지원서가 왔어요", "신입 부원을 모집해요", clubPath(targets));
      case CLUB_MEMBER -> new Sample(clubName(targets) + " 부원이 됐어요", "동아리에서 부원과 채팅방을 확인해 보세요.",
          clubPath(targets));
      case CLUB_JOIN_REQUESTED -> new Sample(clubName(targets) + "에 가입 신청이 왔어요", "신청한 학생을 확인해 보세요.", clubPath(targets));
      case CLUB_JOIN_RESULT -> new Sample(clubName(targets) + " 가입 신청을 확인했어요", "눌러서 결과를 확인해 보세요.", "/clubs/mine");
      case CLUB_MANAGER -> new Sample(clubName(targets) + " 운영진이 됐어요", "이제 부원과 명부를 관리할 수 있어요.", "/clubs/mine");
      case CLUB_ROSTER -> new Sample(clubName(targets) + " 명부를 확인해 주세요", "내 정보가 맞는지 보고 알려 주세요.",
          targets.club().map(club -> "/clubs/" + club.id() + "/roster/me").orElse("/clubs/mine"));
      case CLUB_NOTICE -> new Sample(clubName(targets) + " 공지가 새로 올라왔어요", "이번 주 정기 모임 안내", clubPath(targets));
      case CLUB_EVENT -> new Sample(clubName(targets) + " 행사가 내일이에요", "종강총회 · 12월 27일 (일) 18:00 · 학생회관", clubPath(targets));
      case CLUB_POLL -> new Sample(clubName(targets) + " 투표가 시작됐어요", "엠티 날짜를 골라 주세요", clubPath(targets));
      case CLUB_GUIDE -> new Sample("세종캠퍼스에서 안내를 보냈어요", "새 학기 모집 글 쓰는 방법", clubPath(targets));
      case CLUB_APPLICATION -> new Sample(clubName(targets) + " 운영진이 됐어요", "이제 소개를 고치고 모집 글을 올릴 수 있어요.", "/clubs/mine");
      case FRIEND_REQUEST -> new Sample("세종이 님이 친구 요청을 보냈어요", "24학번 컴퓨터공학과", "/friends");
      case FRIEND_ADDED -> new Sample("세종이 님과 친구가 됐어요", "24학번 컴퓨터공학과", "/friends");
      case INVITE_JOINED -> new Sample("초대한 친구가 가입했어요", "50크레딧을 받았어요.", "/me/invite");
      case TODO_CHEER -> new Sample("세종이 님이 내 할 일을 응원했어요", "할 일을 열어 확인해 보세요.", "/todos");
      case MEET_INVITED -> new Sample("세종이 님이 약속에 불렀어요", "운영체제 팀플 회의", "/meets");
      case MEET_CONFIRMED -> new Sample("약속 시간을 정했어요", "운영체제 팀플 회의 · 1월 4일 (월) 14:00~17:00", "/meets");
      case EVENT_OPEN -> new Sample("기말고사 간식 나눔 신청이 곧 열려요", "12월 28일 (월) 18:00에 열려요. 미리 들어와서 기다려 주세요.", "/events");
      case EVENT_RESULT -> new Sample("별무리 천체 관측회에 당첨됐어요", "12월 30일 (수) 20:00 · 집현관 옥상", "/events");
      case EVENT_SEAT -> new Sample("기말고사 간식 나눔에 자리가 났어요", "10분 안에 오면 받을 수 있어요. 대양홀 앞 운동장", "/events");
      case EVENT_CANCELED -> new Sample("기말고사 간식 나눔 행사가 취소됐어요", "12월 28일 (월) 18:30 · 대양홀 앞 운동장", "/events");
      case PROMOTION_OPEN -> new Sample("오후 세 시 커피 선착순 이벤트가 곧 열려요", "12월 28일 (월) 15:00에 열려요. 미리 들어와서 기다려 주세요.", "/promotions");
      case PROMOTION_RESULT -> new Sample("축하해요, 당첨됐어요", "첫눈 기념 추첨에서 뽑혔어요. 커피 기프티콘, 12월 31일 (목) 12:00까지 받아 주세요.", "/promotions");
      case STUDY_TIMER -> new Sample("아직 공부 중이에요?", "계속하려면 눌러 주세요. 누르지 않으면 14:20에 끝나요.", "/study-timer");
      case SHOWCASE_APPLICATION -> new Sample("내 서비스 소개를 공개했어요", "이제 학생들이 볼 수 있어요.", "/services/mine");
      case STUDENT_NEWS_APPLICATION -> new Sample("겨울밤 작은 음악회 소식이 올라갔어요", "이제 다른 학생이 볼 수 있어요.", "/student-news/mine");
      case EMOTICON_APPLICATION -> new Sample("동그라미 친구들 이모티콘을 공개했어요", "이제 학생들이 받아서 쓸 수 있어요.", "/emoticons/applications");
      case EXAM_REFUND -> new Sample("족보를 환불했어요", "운영체제 · 500크레딧을 돌려받았어요.", "/exams");
      case SHOP_REQUEST -> new Sample("추천한 가게를 등록했어요", "‘떡볶이’ 검색으로 고른 가게예요.", "/nearby");
      case SERVICE -> new Sample("오늘 밤 점검해요", "밤 11시부터 30분 동안 앱을 쓸 수 없어요.", null);
    };
  }

  private Sample notice(String title, String prefix, Interest category, Targets targets) {
    SampleNotice notice = targets.notices().get(category.name());
    return notice == null ? new Sample(title, prefix + "공지 제목", "/notices")
        : new Sample(title, prefix + shorten(notice.title()), "/notices/" + notice.id());
  }

  private Sample target(String title, Optional<SampleTarget> target, String root) {
    return new Sample(title, target.map(SampleTarget::title).orElse("글 제목"), target.map(it -> root + "/" + it.id()).orElse(root));
  }

  private String feedPath(Targets targets) {
    return targets.feedPost().map(id -> "/community/feed/" + id).orElse("/community?tab=feed");
  }

  private String clubPath(Targets targets) {
    return targets.club().map(club -> "/clubs/" + club.id()).orElse("/clubs");
  }

  private String clubName(Targets targets) {
    return targets.club().map(SampleTarget::title).orElse("동아리");
  }

  // 테스트로 보낼 수 있는 길이에 맞춘다
  private String shorten(String title) {
    return title.length() > 150 ? title.substring(0, 150) + "…" : title;
  }
}
