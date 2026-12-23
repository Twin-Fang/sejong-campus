package com.twinfang.sejongcampus.recommend.application.service;

import com.twinfang.sejongcampus.activity.infrastructure.entity.SavedNotice;
import com.twinfang.sejongcampus.activity.infrastructure.repository.SavedNoticeRepository;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.notice.application.dto.response.NoticeSummaryResponse;
import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import com.twinfang.sejongcampus.notice.infrastructure.repository.NoticeRepository;
import com.twinfang.sejongcampus.recommend.application.dto.response.ExternalRecommendationResponse;
import com.twinfang.sejongcampus.recommend.infrastructure.repository.ExternalPostingRepository;
import com.twinfang.sejongcampus.recommend.infrastructure.repository.ExternalPostingRepository.Posting;
import com.twinfang.sejongcampus.search.infrastructure.client.WorkerClient;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;
import java.util.function.Function;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

// 워커 응답을 기다리는 동안 DB 연결을 잡지 않도록 트랜잭션을 걸지 않는다
@Service
@RequiredArgsConstructor
public class ExternalRecommendService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  private static final int CANDIDATE_LIMIT = 20;
  // 후보마다 AI에 보내는 글자 수
  private static final int SUMMARY_LENGTH = 500;

  private final MemberService memberService;
  private final SavedNoticeRepository savedNoticeRepository;
  private final NoticeRepository noticeRepository;
  private final ExternalPostingRepository externalPostingRepository;
  private final WorkerClient workerClient;

  // 고르는 데 몇 초가 걸리고 비용이 들어, 전공과 진로가 같으면 그날은 다시 고르지 않는다
  private final Map<Student, List<Recommended>> recommendedByStudent = new ConcurrentHashMap<>();

  private record Student(Interest category, String major, String careerGoal, LocalDate day) {
  }

  private record Recommended(UUID noticeId, String reason) {
  }

  public List<ExternalRecommendationResponse> getRecommendations(UUID memberId, Interest category) {
    Member member = memberService.getMember(memberId);
    LocalDate today = LocalDate.now(SEOUL);
    Student student = new Student(category, member.getMajor(), member.getCareerGoal(), today);
    List<Recommended> recommended = recommendedByStudent.get(student);
    if (recommended == null) {
      recommended = recommend(student);
      recommendedByStudent.keySet().removeIf(key -> !key.day().equals(today));
      recommendedByStudent.put(student, recommended);
    }
    Map<UUID, Notice> notices = noticeRepository.findAllById(recommended.stream().map(Recommended::noticeId).toList()).stream()
        .collect(Collectors.toMap(Notice::getId, Function.identity()));
    Set<UUID> saved = savedNoticeRepository.findAllWithNotice(memberId).stream()
        .map(SavedNotice::getNoticeId)
        .collect(Collectors.toSet());
    return recommended.stream()
        .map(item -> new ExternalRecommendationResponse(NoticeSummaryResponse.from(notices.get(item.noticeId())),
            saved.contains(item.noticeId()), item.reason()))
        .toList();
  }

  // 임베딩으로 가까운 글을 추린 뒤 AI가 정말 맞는 것만 고른다. 거리만으로는 누구에게나 가까운 글을 거르지 못한다
  private List<Recommended> recommend(Student student) {
    String query = String.join(" ", student.major(), student.careerGoal(), student.category().getLabel());
    List<Posting> postings = externalPostingRepository.findNearest(student.category(), workerClient.embed(query), student.day(),
        CANDIDATE_LIMIT);
    if (postings.isEmpty()) {
      return List.of();
    }
    return workerClient.pickPostings(student.category().getLabel(), student.major(), student.careerGoal(),
            postings.stream().map(this::toDocument).toList()).stream()
        .filter(pick -> pick.number() >= 1 && pick.number() <= postings.size())
        .map(pick -> new Recommended(postings.get(pick.number() - 1).noticeId(), pick.reason()))
        .toList();
  }

  private String toDocument(Posting posting) {
    String summary = posting.summary().substring(0, Math.min(SUMMARY_LENGTH, posting.summary().length()));
    return "제목: %s\n주최: %s\n%s".formatted(posting.title(), posting.organization(), summary);
  }
}
