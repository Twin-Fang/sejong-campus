package com.twinfang.sejongcampus.game.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.game.application.dto.request.FoodRequest;
import com.twinfang.sejongcampus.game.application.dto.response.AdminFoodsResponse;
import com.twinfang.sejongcampus.game.application.dto.response.GameFoodsResponse.Category;
import com.twinfang.sejongcampus.game.infrastructure.repository.GameFoodRepository;
import com.twinfang.sejongcampus.game.infrastructure.repository.GameFoodRepository.FoodRow;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

/** 점심 메뉴의 음식과 종류를 고친다. 바꾸면 학생 화면에 바로 보인다 */
@Service
@RequiredArgsConstructor
@Transactional
public class AdminFoodService {

  private final GameFoodRepository foodRepository;
  private final GameFoodService gameFoodService;
  private final FileService fileService;
  private final AdminActionRepository adminActionRepository;

  @Transactional(readOnly = true)
  public AdminFoodsResponse getFoods() {
    List<FoodRow> foods = foodRepository.findAll();
    Map<UUID, String> images = gameFoodService.findImages(foods);
    return new AdminFoodsResponse(foodRepository.findCategories(), foods.stream()
        .map(it -> new AdminFoodsResponse.Food(it.id(), it.categoryId(), it.name(), it.art(), images.get(it.id()), it.hidden(), it.updatedAt())).toList());
  }

  public void create(FoodRequest request, MultipartFile image, String admin) {
    requireCategory(request.categoryId());
    UUID id = foodRepository.create(request.categoryId(), request.name()).orElseThrow(() -> new CustomException(ErrorCode.GAME_FOOD_TAKEN));
    if (image != null) {
      fileService.saveByAdmin(FilePurpose.GAME_FOOD_IMAGE, id, image);
    }
    adminActionRepository.insert(admin, AdminActionType.GAME_FOOD_CREATE, request.name());
  }

  public void update(UUID id, FoodRequest request, MultipartFile image, String admin) {
    FoodRow food = requireFood(id);
    requireCategory(request.categoryId());
    try {
      foodRepository.update(id, request.categoryId(), request.name());
    } catch (DuplicateKeyException e) {
      throw new CustomException(ErrorCode.GAME_FOOD_TAKEN);
    }
    if (image != null || request.removeImage()) {
      fileService.deleteAll(FilePurpose.GAME_FOOD_IMAGE, id, false);
    }
    if (image != null) {
      fileService.saveByAdmin(FilePurpose.GAME_FOOD_IMAGE, id, image);
    }
    adminActionRepository.insert(admin, AdminActionType.GAME_FOOD_UPDATE, food.name().equals(request.name()) ? food.name() : food.name() + " → " + request.name());
  }

  public void setHidden(UUID id, boolean hidden, String admin) {
    FoodRow food = requireFood(id);
    if (food.hidden() == hidden) {
      return;
    }
    foodRepository.setHidden(id, hidden);
    adminActionRepository.insert(admin, hidden ? AdminActionType.GAME_FOOD_HIDE : AdminActionType.GAME_FOOD_RESTORE, food.name());
  }

  /** 넣은 수를 준다. 이미 있는 이름은 건너뛴다 */
  public int createAll(List<FoodRequest> foods, String admin) {
    foods.stream().map(FoodRequest::categoryId).distinct().forEach(this::requireCategory);
    List<String> created = foods.stream().filter(it -> foodRepository.create(it.categoryId(), it.name()).isPresent()).map(FoodRequest::name).toList();
    if (!created.isEmpty()) {
      adminActionRepository.insert(admin, AdminActionType.GAME_FOOD_CREATE, created.stream().collect(Collectors.joining(", ")));
    }
    return created.size();
  }

  public void createCategory(String name, String admin) {
    try {
      foodRepository.createCategory(name);
    } catch (DuplicateKeyException e) {
      throw new CustomException(ErrorCode.GAME_FOOD_CATEGORY_TAKEN);
    }
    adminActionRepository.insert(admin, AdminActionType.GAME_FOOD_CATEGORY_CREATE, name);
  }

  public void renameCategory(UUID id, String name, String admin) {
    String before = requireCategory(id).name();
    try {
      foodRepository.renameCategory(id, name);
    } catch (DuplicateKeyException e) {
      throw new CustomException(ErrorCode.GAME_FOOD_CATEGORY_TAKEN);
    }
    adminActionRepository.insert(admin, AdminActionType.GAME_FOOD_CATEGORY_UPDATE, before + " → " + name);
  }

  private FoodRow requireFood(UUID id) {
    return foodRepository.find(id).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  private Category requireCategory(UUID id) {
    return foodRepository.findCategories().stream().filter(it -> it.id().equals(id)).findFirst()
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }
}
