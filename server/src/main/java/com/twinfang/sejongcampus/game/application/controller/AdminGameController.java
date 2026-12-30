package com.twinfang.sejongcampus.game.application.controller;

import com.twinfang.sejongcampus.admin.application.dto.response.AdminActionResponse;
import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.game.application.dto.request.FoodBulkRequest;
import com.twinfang.sejongcampus.game.application.dto.request.FoodCategoryRequest;
import com.twinfang.sejongcampus.game.application.dto.request.FoodHiddenRequest;
import com.twinfang.sejongcampus.game.application.dto.request.FoodRequest;
import com.twinfang.sejongcampus.game.application.dto.request.GameCloseRequest;
import com.twinfang.sejongcampus.game.application.dto.request.GameEnabledRequest;
import com.twinfang.sejongcampus.game.application.dto.response.AdminFoodsResponse;
import com.twinfang.sejongcampus.game.application.dto.response.AdminGameResponse;
import com.twinfang.sejongcampus.game.application.dto.response.AdminGameRoomDetailResponse;
import com.twinfang.sejongcampus.game.application.dto.response.AdminGameRoomResponse;
import com.twinfang.sejongcampus.game.application.service.AdminFoodService;
import com.twinfang.sejongcampus.game.application.service.AdminGameService;
import com.twinfang.sejongcampus.game.core.GameType;
import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RequestPart;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

@RestController
@RequestMapping("/api/admin/games")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.GAME)
public class AdminGameController {

  private final AdminGameService gameService;
  private final AdminFoodService foodService;
  private final AdminAuthService adminAuthService;

  @GetMapping
  public List<AdminGameResponse> getGames() {
    return gameService.getGames();
  }

  @PutMapping("/{game}/enabled")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void setEnabled(@PathVariable GameType game, @Valid @RequestBody GameEnabledRequest request, @AuthenticationPrincipal Jwt jwt) {
    gameService.setEnabled(game, request.enabled(), admin(jwt));
  }

  @GetMapping("/rooms")
  public List<AdminGameRoomResponse> getRooms(@RequestParam(defaultValue = "false") boolean reportedOnly) {
    return gameService.getRooms(reportedOnly);
  }

  @GetMapping("/rooms/{id}")
  public AdminGameRoomDetailResponse getRoom(@PathVariable UUID id) {
    return gameService.getRoom(id);
  }

  @PostMapping("/rooms/{id}/close")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void close(@PathVariable UUID id, @Valid @RequestBody GameCloseRequest request, @AuthenticationPrincipal Jwt jwt) {
    gameService.close(id, request.reason(), admin(jwt));
  }

  /** 신고를 문제없음으로 끝낸다 */
  @PutMapping("/rooms/{id}/reports")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void dismissReports(@PathVariable UUID id, @AuthenticationPrincipal Jwt jwt) {
    gameService.dismissReports(id, admin(jwt));
  }

  @GetMapping("/actions")
  public List<AdminActionResponse> getActions() {
    return gameService.getActions();
  }

  @GetMapping("/foods")
  public AdminFoodsResponse getFoods() {
    return foodService.getFoods();
  }

  @PostMapping(path = "/foods", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void createFood(@Valid @RequestPart FoodRequest food, @RequestPart(required = false) MultipartFile file, @AuthenticationPrincipal Jwt jwt) {
    foodService.create(food, file, admin(jwt));
  }

  @PutMapping(path = "/foods/{id}", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void updateFood(@PathVariable UUID id, @Valid @RequestPart FoodRequest food, @RequestPart(required = false) MultipartFile file,
      @AuthenticationPrincipal Jwt jwt) {
    foodService.update(id, food, file, admin(jwt));
  }

  @PutMapping("/foods/{id}/hidden")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void setFoodHidden(@PathVariable UUID id, @Valid @RequestBody FoodHiddenRequest request, @AuthenticationPrincipal Jwt jwt) {
    foodService.setHidden(id, request.hidden(), admin(jwt));
  }

  /** 넣은 음식의 수를 준다 */
  @PostMapping("/foods/bulk")
  public int createFoods(@Valid @RequestBody FoodBulkRequest request, @AuthenticationPrincipal Jwt jwt) {
    return foodService.createAll(request.foods(), admin(jwt));
  }

  @PostMapping("/food-categories")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void createCategory(@Valid @RequestBody FoodCategoryRequest request, @AuthenticationPrincipal Jwt jwt) {
    foodService.createCategory(request.name(), admin(jwt));
  }

  @PutMapping("/food-categories/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void renameCategory(@PathVariable UUID id, @Valid @RequestBody FoodCategoryRequest request, @AuthenticationPrincipal Jwt jwt) {
    foodService.renameCategory(id, request.name(), admin(jwt));
  }

  private String admin(Jwt jwt) {
    return adminAuthService.displayName(jwt.getSubject());
  }
}
