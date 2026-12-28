package com.bolman.boardingpass.ui

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.bolman.boardingpass.domain.BoardingTicket
import com.bolman.boardingpass.domain.Countdown
import com.bolman.boardingpass.domain.countdownTo
import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.flow
import kotlinx.coroutines.flow.flowOn
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.flow.stateIn

sealed interface BoardingPassUiState {
    data object Loading : BoardingPassUiState

    data object NotFound : BoardingPassUiState

    data class Ready(val passes: List<Pass>, val countdown: Countdown) : BoardingPassUiState
}

data class Pass(val ticket: BoardingTicket, val qr: QrMatrix)

class BoardingPassViewModel(
    tickets: Flow<List<BoardingTicket>>,
    now: () -> Long,
    computation: CoroutineDispatcher,
) : ViewModel() {
    private val seconds = flow {
        while (true) {
            emit(now())
            delay(1_000)
        }
    }

    // Encoding a QR code is real work, so it runs once per change, not once per second.
    private val passes = tickets.map { list -> list.map { Pass(it, encodeQr(it.qrToken)) } }.flowOn(computation)

    val state: StateFlow<BoardingPassUiState> = combine(passes, seconds) { passes, now ->
        if (passes.isEmpty()) {
            BoardingPassUiState.NotFound
        } else {
            BoardingPassUiState.Ready(passes, countdownTo(passes.first().ticket.departureMillis, now))
        }
    }.stateIn(viewModelScope, SharingStarted.WhileSubscribed(5_000), BoardingPassUiState.Loading)
}
