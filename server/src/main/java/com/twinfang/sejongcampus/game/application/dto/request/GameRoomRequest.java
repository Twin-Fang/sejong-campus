package com.twinfang.sejongcampus.game.application.dto.request;

import com.twinfang.sejongcampus.game.core.GameSetup;
import com.twinfang.sejongcampus.game.core.GameType;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

/** nickname은 방에서 쓸 이름이다 */
public record GameRoomRequest(
    @NotBlank(message = "방 이름을 적어 주세요.") @Size(max = 20, message = "방 이름은 20자까지 적을 수 있어요.") String name,
    @NotBlank(message = "방에서 쓸 이름을 적어 주세요.") @Size(max = 6, message = "이름은 6자까지 적을 수 있어요.") String nickname,
    @NotNull GameType game,
    @NotNull @Valid GameSetup setup) {
}
