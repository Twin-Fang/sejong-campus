package com.twinfang.sejongcampus.game.application.dto.request;

import com.twinfang.sejongcampus.game.core.GameSetup;
import com.twinfang.sejongcampus.game.core.GameType;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;

public record GameSetupRequest(@NotNull GameType game, @NotNull @Valid GameSetup setup) {
}
