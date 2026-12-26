package com.twinfang.sejongcampus.game.application.service;

import com.twinfang.sejongcampus.cafeteria.application.dto.response.CafeteriaResponse;
import com.twinfang.sejongcampus.cafeteria.application.dto.response.CafeteriaResponse.Menu;
import com.twinfang.sejongcampus.cafeteria.application.service.CafeteriaService;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.game.application.dto.response.GameFoodsResponse;
import com.twinfang.sejongcampus.game.application.dto.response.GameFoodsResponse.Category;
import com.twinfang.sejongcampus.game.core.GameResult.Food;
import com.twinfang.sejongcampus.game.core.GameSetup.Lunch;
import com.twinfang.sejongcampus.game.infrastructure.repository.GameFoodRepository;
import com.twinfang.sejongcampus.game.infrastructure.repository.GameFoodRepository.FoodRow;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.Collection;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

/** 점심 메뉴 추천이 고르는 음식 */
@Service
@RequiredArgsConstructor
public class GameFoodService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  private static final String LUNCH_MEAL = "중식";
  private static final String TODAY_LUNCH = "오늘의 점심";
  // 종류를 모르는 교내 식당 메뉴의 뚜껑 색
  private static final int PLAIN_TONE = 6;

  private final GameFoodRepository foodRepository;
  private final CafeteriaService cafeteriaService;
  private final FileService fileService;

  public GameFoodsResponse getFoods() {
    List<FoodRow> foods = foodRepository.findAll().stream().filter(it -> !it.hidden()).toList();
    Map<UUID, String> images = findImages(foods);
    Set<UUID> used = foods.stream().map(FoodRow::categoryId).collect(Collectors.toSet());
    return new GameFoodsResponse(foodRepository.findCategories().stream().filter(it -> used.contains(it.id())).toList(),
        foods.stream().map(it -> new GameFoodsResponse.Food(it.id(), it.categoryId(), it.name(), it.art(), images.get(it.id()))).toList());
  }

  /** 늘 파는 메뉴와 오늘의 점심. 여러 식당에 같은 이름이 있으면 먼저 나온 식당의 것만 남긴다 */
  public List<Food> getCafeteriaMenus() {
    String today = LocalDate.now(SEOUL).toString();
    Map<String, FoodRow> known = foodRepository.findAll().stream().collect(Collectors.toMap(FoodRow::name, Function.identity()));
    Map<UUID, String> images = findImages(known.values());
    Map<String, Food> menus = new LinkedHashMap<>();
    for (CafeteriaResponse place : cafeteriaService.getCafeterias()) {
      place.menus().stream().filter(menu -> menu.date() == null && isMeal(menu)).map(Menu::name).map(String::strip).forEach(name -> {
        FoodRow food = known.get(name);
        menus.putIfAbsent(name, new Food(name, place.name(), food == null ? null : food.art(), food == null ? null : images.get(food.id()), PLAIN_TONE));
      });
      // 날마다 바뀌는 식단은 반찬까지 한 줄에 적혀 있어 식당 이름으로 넣는다
      if (place.menus().stream().anyMatch(menu -> today.equals(menu.date()) && (menu.meal() == null || menu.meal().contains(LUNCH_MEAL)))) {
        menus.putIfAbsent(place.name(), new Food(place.name(), TODAY_LUNCH, null, null, PLAIN_TONE));
      }
    }
    return List.copyOf(menus.values());
  }

  /** 방장이 고른 것 가운데 지금 돌릴 수 있는 음식 */
  public List<Food> findCandidates(Lunch setup) {
    if (setup.cafeteria()) {
      return getCafeteriaMenus().stream().filter(it -> !setup.excludedNames().contains(it.name())).toList();
    }
    GameFoodsResponse found = getFoods();
    Map<UUID, Category> categories = found.categories().stream().collect(Collectors.toMap(Category::id, Function.identity()));
    return found.foods().stream()
        .filter(it -> !setup.excludedCategoryIds().contains(it.categoryId()) && !setup.excludedNames().contains(it.name()))
        .map(it -> new Food(it.name(), categories.get(it.categoryId()).name(), it.art(), it.imageUrl(), categories.get(it.categoryId()).tone()))
        .toList();
  }

  Map<UUID, String> findImages(Collection<FoodRow> foods) {
    Map<UUID, List<FileResponse>> images = foods.isEmpty() ? Map.of()
        : fileService.findByTargets(FilePurpose.GAME_FOOD_IMAGE, foods.stream().map(FoodRow::id).toList());
    return images.entrySet().stream().collect(Collectors.toMap(Map.Entry::getKey, it -> it.getValue().getFirst().url()));
  }

  // "치즈추가"처럼 따로 먹을 수 없는 것은 뺀다
  private boolean isMeal(Menu menu) {
    return menu.name() != null && !menu.name().isBlank() && !menu.name().contains("추가");
  }
}
