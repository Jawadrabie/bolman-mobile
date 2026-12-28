package com.bolman.boardingpass

import app.cash.turbine.test
import com.bolman.boardingpass.domain.BoardingTicket
import com.bolman.boardingpass.domain.Countdown
import com.bolman.boardingpass.ui.BoardingPassUiState
import com.bolman.boardingpass.ui.BoardingPassViewModel
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.flow.MutableSharedFlow
import kotlinx.coroutines.test.StandardTestDispatcher
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.currentTime
import kotlinx.coroutines.test.resetMain
import kotlinx.coroutines.test.runTest
import kotlinx.coroutines.test.setMain
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Before
import org.junit.Test

@OptIn(ExperimentalCoroutinesApi::class)
class BoardingPassViewModelTest {
    private val dispatcher = StandardTestDispatcher()
    private val scope = TestScope(dispatcher)
    private val tickets = MutableSharedFlow<List<BoardingTicket>>(replay = 1)

    @Before
    fun setUp() = Dispatchers.setMain(dispatcher)

    @After
    fun tearDown() = Dispatchers.resetMain()

    private fun viewModel() = BoardingPassViewModel(tickets, now = { scope.currentTime }, computation = dispatcher)

    @Test
    fun `loads, counts down every second and ends as departed`() = scope.runTest {
        viewModel().state.test {
            assertEquals(BoardingPassUiState.Loading, awaitItem())
            tickets.emit(listOf(ticket(departure = 2_000)))
            assertEquals(Countdown.Remaining(0, 0, 0, 2), (awaitItem() as BoardingPassUiState.Ready).countdown)
            assertEquals(Countdown.Remaining(0, 0, 0, 1), (awaitItem() as BoardingPassUiState.Ready).countdown)
            assertEquals(Countdown.Departed, (awaitItem() as BoardingPassUiState.Ready).countdown)
            expectNoEvents()
        }
    }

    @Test
    fun `a cancelled booking disappears while the screen is open`() = scope.runTest {
        viewModel().state.test {
            assertEquals(BoardingPassUiState.Loading, awaitItem())
            tickets.emit(listOf(ticket()))
            assertEquals("t1", (awaitItem() as BoardingPassUiState.Ready).passes.single().ticket.ticketId)
            tickets.emit(emptyList())
            assertEquals(BoardingPassUiState.NotFound, awaitItem())
        }
    }
}
