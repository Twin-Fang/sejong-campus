package com.twinfang.sejongcampus.exam.infrastructure.migration;

import com.twinfang.sejongcampus.exam.application.service.ExamPreviewMaker;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.file.core.FileType;
import com.twinfang.sejongcampus.file.infrastructure.storage.FileStorage;
import java.io.IOException;
import java.io.InputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.sql.Types;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.flywaydb.core.api.migration.BaseJavaMigration;
import org.flywaydb.core.api.migration.Context;
import org.springframework.core.io.ClassPathResource;
import org.springframework.core.io.FileSystemResource;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.jdbc.datasource.SingleConnectionDataSource;
import org.springframework.stereotype.Component;

// 예시 족보. 산 학생이 PDF를 받을 수 있게 저장소에 파일도 넣어야 해서 SQL이 아니라 자바로 쓴다. 내용은 모두 새로 쓴 정리본이다
@Component
@RequiredArgsConstructor
public class V20261224_231000__add_sample_exam_materials extends BaseJavaMigration {

  private static final List<Sample> SAMPLES = List.of(
      new Sample(1, "009952", "자료구조및실습", "강도윤", "2026년 1학기", "data-structures", "자료구조_기말정리.pdf", 4,
          "복잡도 표, 트리 순회, 정렬 비교, 그래프까지 기말 범위를 정리했어요. 확인 문제와 풀이가 있어요."),
      new Sample(2, "004310", "운영체제", "문하준", "2026년 1학기", "operating-systems", "운영체제_정리.pdf", 9,
          "스케줄링, 페이지 교체, 주소 변환 계산을 예제로 풀었어요. 시험 직전에 보기 좋아요."),
      new Sample(4, "007219", "데이터베이스", "윤서아", "2026년 1학기", "database", "데이터베이스_시험정리.pdf", 13,
          "정규화 단계, SQL 처리 순서, 고립 수준 표를 한 번에 볼 수 있어요."),
      new Sample(3, "001725", "선형대수", "노은재", "2026년 2학기", "linear-algebra", "선형대수_공식과예제.pdf", 6,
          "역행렬이 있다는 말과 같은 조건 모음, 고윳값 구하는 순서와 검산법을 적었어요."),
      new Sample(2, "001342", "미시경제학", "오세린", "2026년 1학기", "microeconomics", "미시경제학_핵심정리.pdf", 17,
          "탄력성, 소비자 선택, 독점 문제를 숫자로 풀어 봤어요. 서술형 준비에 써 보세요."),
      new Sample(6, "007330", "확률및통계", "표지훈", "2026년 2학기", "probability", "확률및통계_분포정리.pdf", 2,
          "분포마다 언제 쓰는지와 평균, 분산을 표로 모았어요. 신뢰구간과 검정 예제도 있어요."));

  private final FileStorage fileStorage;
  private final ExamPreviewMaker previewMaker;

  private record Sample(int seller, String courseNumber, String courseName, String instructor, String termName, String resource,
      String fileName, int daysAgo, String description) {
  }

  @Override
  public void migrate(Context context) throws IOException {
    JdbcClient jdbcClient = JdbcClient.create(new SingleConnectionDataSource(context.getConnection(), true));
    for (Sample sample : SAMPLES) {
      Path temp = Files.createTempFile("sample-exam-", ".pdf");
      try {
        try (InputStream input = new ClassPathResource("sample-exams/" + sample.resource() + ".pdf").getInputStream()) {
          Files.copy(input, temp, StandardCopyOption.REPLACE_EXISTING);
        }
        insert(jdbcClient, sample, temp);
      } finally {
        Files.deleteIfExists(temp);
      }
    }
  }

  private void insert(JdbcClient jdbcClient, Sample sample, Path file) throws IOException {
    UUID sellerId = jdbcClient.sql("SELECT id FROM member WHERE student_id = :studentId")
        .param("studentId", "sample-" + sample.seller())
        .query(UUID.class)
        .single();
    UUID materialId = jdbcClient.sql("""
            INSERT INTO exam_material (seller_id, kind, course_number, course_name, instructor, term_name, description, preview, created_at)
            VALUES (:sellerId, 'SUMMARY', :courseNumber, :courseName, :instructor, :termName, :description, :preview,
              now() - :daysAgo * INTERVAL '1 day') RETURNING id""")
        .param("sellerId", sellerId)
        .param("courseNumber", sample.courseNumber())
        .param("courseName", sample.courseName())
        .param("instructor", sample.instructor())
        .param("termName", sample.termName())
        .param("description", sample.description())
        .param("preview", previewMaker.make(FileType.PDF, new FileSystemResource(file)), Types.BINARY)
        .param("daysAgo", sample.daysAgo())
        .query(UUID.class)
        .single();
    LocalDate today = LocalDate.now();
    String key = "private/%s/%d/%02d/%s.pdf".formatted(FilePurpose.EXAM_MATERIAL.getFolder(), today.getYear(), today.getMonthValue(),
        UUID.randomUUID());
    jdbcClient.sql("""
            INSERT INTO stored_file (id, owner_id, purpose, storage_key, original_name, file_type, size_bytes, sha256, target_id,
              created_at, updated_at)
            VALUES (gen_random_uuid(), :sellerId, 'EXAM_MATERIAL', :key, :fileName, 'PDF', :size, encode(sha256(:content), 'hex'),
              :materialId, now(), now())""")
        .param("sellerId", sellerId)
        .param("key", key)
        .param("fileName", sample.fileName())
        .param("size", Files.size(file))
        .param("content", Files.readAllBytes(file), Types.BINARY)
        .param("materialId", materialId)
        .update();
    fileStorage.save(key, file);
  }
}
