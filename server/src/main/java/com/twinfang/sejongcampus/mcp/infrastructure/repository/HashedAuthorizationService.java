package com.twinfang.sejongcampus.mcp.infrastructure.repository;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.Principal;
import java.util.Base64;
import java.util.List;
import java.util.function.UnaryOperator;
import org.springframework.jdbc.core.JdbcOperations;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.oauth2.core.OAuth2AccessToken;
import org.springframework.security.oauth2.core.OAuth2AuthenticationException;
import org.springframework.security.oauth2.core.OAuth2ErrorCodes;
import org.springframework.security.oauth2.core.OAuth2RefreshToken;
import org.springframework.security.oauth2.core.endpoint.OAuth2ParameterNames;
import org.springframework.security.oauth2.server.authorization.JdbcOAuth2AuthorizationService;
import org.springframework.security.oauth2.server.authorization.OAuth2Authorization;
import org.springframework.security.oauth2.server.authorization.OAuth2AuthorizationCode;
import org.springframework.security.oauth2.server.authorization.OAuth2TokenType;
import org.springframework.security.oauth2.server.authorization.client.RegisteredClientRepository;
import org.springframework.stereotype.Repository;
import org.springframework.transaction.annotation.Transactional;

/** 라이브러리는 토큰을 그대로 저장한다. DB가 새어 나가도 쓸 수 없게 저장할 때 해시로 바꾸고, 찾을 때는 받은 토큰만 되돌려 준다 */
@Repository
public class HashedAuthorizationService extends JdbcOAuth2AuthorizationService {

  // 이미 바꾼 값을 다시 바꾸지 않게 하는 표시. 발급하는 토큰에는 ':'이 들어가지 않는다
  private static final String PREFIX = "sha256:";

  public HashedAuthorizationService(JdbcOperations jdbcOperations, RegisteredClientRepository clientRepository) {
    super(jdbcOperations, clientRepository);
  }

  /**
   * 못 쓰게 된 연결은 남기지 않고 지운다. 바꾼 refresh 토큰은 다시 쓰이는지 보려고 적어 둔다.
   * 라이브러리는 행이 없으면 새로 넣는다. 토큰을 바꾸는 사이에 끊은 연결이 되살아나지 않게, 허용한 뒤에는 행을 먼저 잡고 없으면 거절한다
   */
  @Override
  @Transactional
  public void save(OAuth2Authorization authorization) {
    if (authorization.getRefreshToken() != null && authorization.getRefreshToken().isInvalidated()) {
      remove(authorization);
      return;
    }
    if (authorization.getToken(OAuth2AuthorizationCode.class) != null && getJdbcOperations()
        .queryForList("SELECT id FROM oauth2_authorization WHERE id = ? FOR UPDATE", String.class, authorization.getId()).isEmpty()) {
      throw new OAuth2AuthenticationException(OAuth2ErrorCodes.INVALID_GRANT);
    }
    if (authorization.getRefreshToken() != null) {
      getJdbcOperations().update("""
          INSERT INTO oauth2_used_refresh_token (token_value, authorization_id)
          SELECT refresh_token_value, id FROM oauth2_authorization WHERE id = ? AND refresh_token_value <> ?
          ON CONFLICT DO NOTHING""", authorization.getId(), hash(authorization.getRefreshToken().getToken().getTokenValue()));
    }
    // 허용한 학생의 로그인 토큰과 접속 주소가 함께 저장되지 않게 회원 id만 남긴다
    super.save(OAuth2Authorization.from(replaceTokens(authorization, HashedAuthorizationService::hash))
        .attribute(Principal.class.getName(), UsernamePasswordAuthenticationToken.authenticated(authorization.getPrincipalName(), null, List.of()))
        .build());
  }

  @Override
  public OAuth2Authorization findByToken(String token, OAuth2TokenType tokenType) {
    if (tokenType != null && OAuth2ParameterNames.STATE.equals(tokenType.getValue())) {
      return super.findByToken(token, tokenType);
    }
    // 이미 해시인 것처럼 꾸민 값도 한 번 더 바꿔서 DB의 값으로는 찾을 수 없게 한다
    String hashed = sha256(token);
    OAuth2Authorization found = super.findByToken(hashed, tokenType);
    if (found == null) {
      if (OAuth2TokenType.REFRESH_TOKEN.equals(tokenType)) {
        getJdbcOperations().update(
            "DELETE FROM oauth2_authorization WHERE id = (SELECT authorization_id FROM oauth2_used_refresh_token WHERE token_value = ?)", hashed);
      }
      return null;
    }
    return replaceTokens(found, value -> value.equals(hashed) ? token : value);
  }

  private OAuth2Authorization replaceTokens(OAuth2Authorization authorization, UnaryOperator<String> change) {
    OAuth2Authorization.Builder builder = OAuth2Authorization.from(authorization);
    OAuth2Authorization.Token<OAuth2AuthorizationCode> code = authorization.getToken(OAuth2AuthorizationCode.class);
    if (code != null) {
      OAuth2AuthorizationCode old = code.getToken();
      builder.token(new OAuth2AuthorizationCode(change.apply(old.getTokenValue()), old.getIssuedAt(), old.getExpiresAt()));
    }
    if (authorization.getAccessToken() != null) {
      OAuth2AccessToken old = authorization.getAccessToken().getToken();
      builder.token(new OAuth2AccessToken(old.getTokenType(), change.apply(old.getTokenValue()), old.getIssuedAt(), old.getExpiresAt(), old.getScopes()));
    }
    if (authorization.getRefreshToken() != null) {
      OAuth2RefreshToken old = authorization.getRefreshToken().getToken();
      builder.token(new OAuth2RefreshToken(change.apply(old.getTokenValue()), old.getIssuedAt(), old.getExpiresAt()));
    }
    return builder.build();
  }

  private static String hash(String value) {
    return value.startsWith(PREFIX) ? value : sha256(value);
  }

  private static String sha256(String value) {
    try {
      return PREFIX + Base64.getUrlEncoder().withoutPadding()
          .encodeToString(MessageDigest.getInstance("SHA-256").digest(value.getBytes(StandardCharsets.UTF_8)));
    } catch (NoSuchAlgorithmException e) {
      throw new IllegalStateException(e);
    }
  }
}
