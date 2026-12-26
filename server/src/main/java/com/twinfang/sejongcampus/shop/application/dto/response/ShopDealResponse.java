package com.twinfang.sejongcampus.shop.application.dto.response;

import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import java.time.LocalDate;
import java.util.UUID;

/** 제휴 하나. name은 매장이면 고를 때 친 검색어, 아니면 적은 이름이다. 학교 주변 매장이 아니면 shop이 null이다. manage는 그 단체를 맡은 학생과 관리자에게만 준다 */
public record ShopDealResponse(UUID id, String name, ShopResponse shop, String benefit, String terms, LocalDate endsOn, boolean ended, Photo photo,
    Account account, Manage manage) {

  public record Photo(UUID id, String url) {
  }

  public record Account(UUID id, String name, String kind, String logoUrl) {
  }

  /** uploader는 실제로 올린 학생이고, 관리자가 올렸거나 탈퇴했으면 null이다. 학번은 관리자에게만 준다 */
  public record Manage(String hiddenReason, Uploader uploader) {
  }

  public record Uploader(UUID memberId, String studentId, String name) {
  }

  public ShopDealResponse withPhoto(FileResponse file) {
    return new ShopDealResponse(id, name, shop, benefit, terms, endsOn, ended, file == null ? null : new Photo(file.id(), file.url()), account, manage);
  }

  /** 같은 단체를 맡은 학생에게는 올린 학생의 이름만 준다 */
  public ShopDealResponse forOperator() {
    Uploader uploader = manage.uploader() == null ? null : new Uploader(null, null, manage.uploader().name());
    return new ShopDealResponse(id, name, shop, benefit, terms, endsOn, ended, photo, account, new Manage(manage.hiddenReason(), uploader));
  }

  public ShopDealResponse forStudent() {
    return new ShopDealResponse(id, name, shop, benefit, terms, endsOn, ended, photo, account, null);
  }
}
