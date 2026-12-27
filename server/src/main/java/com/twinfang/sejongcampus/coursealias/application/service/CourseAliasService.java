package com.twinfang.sejongcampus.coursealias.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.common.core.SearchText;
import com.twinfang.sejongcampus.coursealias.application.dto.request.CourseAliasRequest;
import com.twinfang.sejongcampus.coursealias.application.dto.response.CourseAliasResponse;
import com.twinfang.sejongcampus.coursealias.infrastructure.repository.CourseAliasRepository;
import com.twinfang.sejongcampus.search.infrastructure.client.WorkerClient.CourseAliases;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.cache.annotation.CacheEvict;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class CourseAliasService {

  private final CourseAliasRepository aliasRepository;
  private final SearchQueryService searchQueryService;
  private final AdminActionRepository adminActionRepository;

  // 별칭도 함께 찾으므로 별칭을 과목 이름으로 바꾸지 않은 검색어를 쓴다
  public Page<CourseAliasResponse> search(String query, int page, int size) {
    return aliasRepository.search(searchQueryService.parse(query).literals().toArray(String[]::new), PageRequest.of(page, size));
  }

  @Transactional
  @CacheEvict(cacheNames = CourseAliasIndex.CACHE, allEntries = true)
  public void update(CourseAliasRequest request, String adminName) {
    List<String> aliases = request.aliases().stream().map(String::strip).distinct().toList();
    if (!aliasRepository.update(request.courseName(), aliases)) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
    adminActionRepository.insert(adminName, AdminActionType.COURSE_ALIAS_UPDATE,
        request.courseName() + " · " + (aliases.isEmpty() ? "별칭 없음" : String.join(", ", aliases)));
  }

  @Transactional
  @CacheEvict(cacheNames = CourseAliasIndex.CACHE, allEntries = true)
  public void saveGenerated(List<CourseAliases> courses) {
    courses.forEach(course -> aliasRepository.insertGenerated(course.courseName(), removeNeedless(course)));
  }

  // AI는 띄어쓰기만 다른 말도 적는다. 과목 이름에 있는 말은 별칭이 없어도 찾는다
  private List<String> removeNeedless(CourseAliases course) {
    String name = SearchText.normalize(course.courseName());
    return course.aliases().stream().filter(alias -> !name.contains(SearchText.normalize(alias))).toList();
  }
}
