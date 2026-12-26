package com.twinfang.sejongcampus.official.infrastructure.repository;

/** 공식 계정의 글이 보이는 규칙. SQL에 :viewerId가 있어야 하고 별칭은 official_account가 a다 */
public final class OfficialSql {

  /** 보는 학생이 맡은 단체인지 */
  public static final String OPERATED = "EXISTS (SELECT 1 FROM official_operator o WHERE o.account_id = a.id AND o.member_id = :viewerId)";
  /** 실제로 올린 학생을 볼 수 있는지 */
  public static final String UPLOADER_SHOWN = OPERATED;
  public static final String VISIBLE = "(a.open AND (" + OPERATED
      + " OR NOT EXISTS (SELECT 1 FROM official_block k WHERE k.account_id = a.id AND k.member_id = :viewerId)))";
  public static final String LOGO_KEY = "(SELECT f.storage_key FROM stored_file f WHERE f.purpose = 'CLUB_LOGO' AND f.target_id = a.id AND f.deleted_at IS NULL"
      + " ORDER BY f.sort_order LIMIT 1)";

  private OfficialSql() {
  }
}
