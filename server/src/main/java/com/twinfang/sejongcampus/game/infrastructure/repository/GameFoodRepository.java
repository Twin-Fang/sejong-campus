package com.twinfang.sejongcampus.game.infrastructure.repository;

import com.twinfang.sejongcampus.game.application.dto.response.GameFoodsResponse.Category;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class GameFoodRepository {

  private final JdbcClient jdbcClient;

  public record FoodRow(UUID id, UUID categoryId, String name, String art, boolean hidden, Instant updatedAt) {
  }

  public List<Category> findCategories() {
    return jdbcClient.sql("SELECT id, name, row_number() OVER (ORDER BY sort_order) - 1 AS tone FROM game_food_category ORDER BY sort_order")
        .query(Category.class).list();
  }

  public List<FoodRow> findAll() {
    return jdbcClient.sql("SELECT * FROM game_food ORDER BY sort_order").query(FoodRow.class).list();
  }

  public Optional<FoodRow> find(UUID id) {
    return jdbcClient.sql("SELECT * FROM game_food WHERE id = :id").param("id", id).query(FoodRow.class).optional();
  }

  /** 같은 이름이 있으면 비어 있다 */
  public Optional<UUID> create(UUID categoryId, String name) {
    return jdbcClient.sql("INSERT INTO game_food (category_id, name) VALUES (:categoryId, :name) ON CONFLICT (name) DO NOTHING RETURNING id")
        .param("categoryId", categoryId).param("name", name).query(UUID.class).optional();
  }

  public void update(UUID id, UUID categoryId, String name) {
    jdbcClient.sql("UPDATE game_food SET category_id = :categoryId, name = :name, updated_at = now() WHERE id = :id")
        .param("id", id).param("categoryId", categoryId).param("name", name).update();
  }

  public void setHidden(UUID id, boolean hidden) {
    jdbcClient.sql("UPDATE game_food SET hidden = :hidden, updated_at = now() WHERE id = :id").param("id", id).param("hidden", hidden).update();
  }

  public void createCategory(String name) {
    jdbcClient.sql("INSERT INTO game_food_category (name) VALUES (:name)").param("name", name).update();
  }

  public void renameCategory(UUID id, String name) {
    jdbcClient.sql("UPDATE game_food_category SET name = :name WHERE id = :id").param("id", id).param("name", name).update();
  }
}
