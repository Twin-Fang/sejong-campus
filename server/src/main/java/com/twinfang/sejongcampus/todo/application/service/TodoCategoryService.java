package com.twinfang.sejongcampus.todo.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.ecampus.application.service.EcampusService;
import com.twinfang.sejongcampus.todo.application.dto.request.TodoCategoryRequest;
import com.twinfang.sejongcampus.todo.application.dto.response.TodoCategoryResponse;
import com.twinfang.sejongcampus.todo.application.dto.response.TodoSettingResponse;
import com.twinfang.sejongcampus.todo.infrastructure.repository.TodoCategoryRepository;
import java.util.HashSet;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 할 일의 분류와 설정 */
@Service
@RequiredArgsConstructor
@Transactional
public class TodoCategoryService {

  private static final int MAX_CATEGORIES = 20;
  private static final String FIRST_NAME = "할 일";
  private static final int FIRST_TONE = 1;

  private final TodoCategoryRepository categoryRepository;
  private final EcampusService ecampusService;

  /** 처음 쓰는 학생에게 분류 하나를 만들어 두고, 집현캠퍼스 마감을 볼지 돌려준다 */
  public boolean open(UUID memberId) {
    if (categoryRepository.createSetting(memberId)) {
      categoryRepository.create(memberId, FIRST_NAME, FIRST_TONE, false);
    }
    return categoryRepository.findShowDeadlines(memberId).orElseThrow(() -> new CustomException(ErrorCode.UNAUTHORIZED));
  }

  public TodoSettingResponse getSetting(UUID memberId) {
    boolean showDeadlines = open(memberId);
    return new TodoSettingResponse(categoryRepository.findAll(memberId), showDeadlines, ecampusService.getConnection(memberId).connected());
  }

  public void updateSetting(UUID memberId, boolean showDeadlines) {
    open(memberId);
    categoryRepository.updateShowDeadlines(memberId, showDeadlines);
  }

  public UUID create(UUID memberId, TodoCategoryRequest request) {
    if (lockAll(memberId).size() >= MAX_CATEGORIES) {
      throw new CustomException(ErrorCode.TODO_CATEGORY_LIMIT);
    }
    return categoryRepository.create(memberId, request.name().strip(), request.tone(), request.friendsVisible());
  }

  public void update(UUID memberId, UUID categoryId, TodoCategoryRequest request) {
    if (!categoryRepository.update(categoryId, memberId, request.name().strip(), request.tone(), request.friendsVisible())) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
  }

  public void reorder(UUID memberId, List<UUID> categoryIds) {
    List<UUID> mine = lockAll(memberId).stream().map(TodoCategoryResponse::id).toList();
    if (categoryIds.size() != mine.size() || !new HashSet<>(categoryIds).equals(new HashSet<>(mine))) {
      throw new CustomException(ErrorCode.INVALID_REQUEST);
    }
    for (int position = 0; position < categoryIds.size(); position++) {
      categoryRepository.updatePosition(categoryIds.get(position), position);
    }
  }

  /** 분류의 할 일과 기록도 함께 지운다 */
  public void delete(UUID memberId, UUID categoryId) {
    List<TodoCategoryResponse> mine = lockAll(memberId);
    if (mine.stream().noneMatch(category -> category.id().equals(categoryId))) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
    if (mine.size() == 1) {
      throw new CustomException(ErrorCode.LAST_TODO_CATEGORY);
    }
    categoryRepository.delete(categoryId);
  }

  private List<TodoCategoryResponse> lockAll(UUID memberId) {
    open(memberId);
    categoryRepository.lock(memberId);
    return categoryRepository.findAll(memberId);
  }
}
