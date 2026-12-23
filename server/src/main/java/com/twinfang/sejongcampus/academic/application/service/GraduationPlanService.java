package com.twinfang.sejongcampus.academic.application.service;

import com.twinfang.sejongcampus.academic.application.dto.response.AcademicResponse;
import com.twinfang.sejongcampus.academic.application.dto.response.AcademicResponse.CourseState;
import com.twinfang.sejongcampus.academic.application.dto.response.AcademicResponse.GraduationResult;
import com.twinfang.sejongcampus.academic.application.dto.response.AcademicResponse.RequiredCourse;
import com.twinfang.sejongcampus.academic.application.dto.response.AcademicResponse.RequiredGroup;
import com.twinfang.sejongcampus.academic.application.dto.response.GraduationPlanResponse;
import com.twinfang.sejongcampus.academic.core.GraduationPlan;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.search.infrastructure.client.WorkerClient;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

// 워커 응답을 기다리는 동안 DB 연결을 잡지 않도록 트랜잭션을 걸지 않는다
@Service
@RequiredArgsConstructor
public class GraduationPlanService {

  // 학교의 줄임말을 그대로 보내면 AI가 전공으로 잘못 읽는다
  private static final Map<String, String> CATEGORY_NAMES = Map.of("공필", "공통교양 필수", "균필", "균형교양 필수", "기필", "학문기초 필수");

  private final AcademicService academicService;
  private final WorkerClient workerClient;

  // 몇 초가 걸리고 비용이 들어, 남은 요건이 그대로면 전에 만든 것을 쓴다
  public GraduationPlanResponse getPlan(UUID memberId) {
    GraduationResult graduation = Optional.ofNullable(academicService.getAcademic(memberId).result())
        .map(AcademicResponse.Result::graduation)
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    String document = toDocument(graduation);
    return GraduationPlanResponse.from(academicService.findPlan(memberId)
        .filter(plan -> plan.document().equals(document))
        .orElseGet(() -> createAndSave(memberId, document)));
  }

  private GraduationPlan createAndSave(UUID memberId, String document) {
    GraduationPlan plan = workerClient.planGraduation(document);
    academicService.savePlan(memberId, plan);
    return plan;
  }

  // 외부 AI로 나가므로 남은 요건만 적는다. 이름, 학번, 평점, 과목별 성적은 넣지 않는다
  private String toDocument(GraduationResult graduation) {
    String credits = graduation.credits().stream()
        .map(credit -> "- %s: 기준 %s학점, 지금 듣는 과목까지 %s학점, 부족 %s학점".formatted(credit.name(),
            credit.required().toPlainString(), credit.earned().toPlainString(), credit.lacking().toPlainString()))
        .collect(Collectors.joining("\n"));
    String certifications = graduation.certifications().stream()
        .map(certification -> "- %s: %s".formatted(certification.name(), certification.status()))
        .collect(Collectors.joining("\n"));
    String groups = graduation.requiredGroups().stream()
        .filter(group -> count(group, CourseState.DONE) < group.requiredCount())
        .map(this::toLine)
        .collect(Collectors.joining("\n"));
    return "[학점]\n%s\n[졸업 인증]\n%s\n[남은 필수과목]\n%s".formatted(credits, certifications, groups.isEmpty() ? "없음" : groups);
  }

  private String toLine(RequiredGroup group) {
    long need = group.requiredCount() - count(group, CourseState.DONE);
    boolean covered = count(group, CourseState.TAKING) >= need;
    return "- %s: 다음 중 %d과목 필요%s: %s".formatted(
        CATEGORY_NAMES.getOrDefault(group.category(), group.category()), need,
        covered ? "(지금 듣는 과목을 통과하면 채워짐)" : "",
        group.courses().stream().filter(course -> course.state() != CourseState.DONE).map(this::toName)
            .collect(Collectors.joining(", ")));
  }

  private String toName(RequiredCourse course) {
    return course.state() == CourseState.TAKING ? course.name() + "(듣는 중)" : course.name();
  }

  private long count(RequiredGroup group, CourseState state) {
    return group.courses().stream().filter(course -> course.state() == state).count();
  }
}
