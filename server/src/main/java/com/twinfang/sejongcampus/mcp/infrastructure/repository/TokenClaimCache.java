package com.twinfang.sejongcampus.mcp.infrastructure.repository;

import java.sql.Timestamp;
import java.time.Instant;
import java.util.concurrent.Callable;
import lombok.RequiredArgsConstructor;
import org.springframework.cache.Cache;
import org.springframework.cache.support.SimpleValueWrapper;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.security.oauth2.server.authorization.authentication.OAuth2TokenSingleUseRegistry.CacheValue;
import org.springframework.stereotype.Repository;

/** 라이브러리의 기본값은 서버 메모리라 서버 두 대가 함께 받을 때 같은 토큰을 두 번 바꿔 줄 수 있어 DB에 둔다. 라이브러리가 쓰는 것만 만든다 */
@Repository
@RequiredArgsConstructor
public class TokenClaimCache implements Cache {

  private final JdbcClient jdbcClient;

  @Override
  public ValueWrapper get(Object key) {
    return jdbcClient.sql("SELECT expires_at FROM oauth2_token_claim WHERE key = :key AND expires_at > now()")
        .param("key", key).query(Timestamp.class).optional().map(it -> new SimpleValueWrapper(it.toInstant())).orElse(null);
  }

  /** 먼저 적은 쪽만 null을 받는다 */
  @Override
  public ValueWrapper putIfAbsent(Object key, Object value) {
    Instant expiresAt = ((CacheValue) value).getExpiresAt();
    boolean claimed = jdbcClient.sql("""
            INSERT INTO oauth2_token_claim AS c (key, expires_at) VALUES (:key, :expiresAt)
            ON CONFLICT (key) DO UPDATE SET expires_at = excluded.expires_at WHERE c.expires_at <= now()""")
        .param("key", key).param("expiresAt", Timestamp.from(expiresAt)).update() > 0;
    return claimed ? null : new SimpleValueWrapper(value);
  }

  @Override
  public void evict(Object key) {
    jdbcClient.sql("DELETE FROM oauth2_token_claim WHERE key = :key").param("key", key).update();
  }

  @Override
  public String getName() {
    return "oauth2_token_claim";
  }

  @Override
  public Object getNativeCache() {
    return jdbcClient;
  }

  @Override
  public <T> T get(Object key, Class<T> type) {
    throw new UnsupportedOperationException();
  }

  @Override
  public <T> T get(Object key, Callable<T> valueLoader) {
    throw new UnsupportedOperationException();
  }

  @Override
  public void put(Object key, Object value) {
    throw new UnsupportedOperationException();
  }

  @Override
  public void clear() {
    throw new UnsupportedOperationException();
  }
}
