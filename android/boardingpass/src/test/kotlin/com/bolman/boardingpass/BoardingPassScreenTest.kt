package com.bolman.boardingpass

import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.bolman.boardingpass.domain.Countdown
import com.bolman.boardingpass.ui.BoardingPassScreen
import com.bolman.boardingpass.ui.BoardingPassTheme
import com.bolman.boardingpass.ui.BoardingPassUiState
import com.bolman.boardingpass.ui.Pass
import com.bolman.boardingpass.ui.encodeQr
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.annotation.Config

@RunWith(AndroidJUnit4::class)
@Config(sdk = [34], qualifiers = "w411dp-h891dp")
class BoardingPassScreenTest {
    @get:Rule
    val compose = createComposeRule()

    private val ready = BoardingPassUiState.Ready(
        passes = listOf(Pass(ticket(passenger = "Sami"), encodeQr("token"))),
        countdown = Countdown.Remaining(0, 1, 2, 3),
    )

    private fun show(state: BoardingPassUiState, onClose: () -> Unit = {}) =
        compose.setContent { BoardingPassTheme(dark = false) { BoardingPassScreen(state, onClose) } }

    @Test
    fun `a ticket shows its route, passenger, countdown and a described QR code`() {
        show(ready)
        compose.onNodeWithText("Aleppo to Damascus").assertIsDisplayed()
        compose.onNodeWithText("Sami").assertIsDisplayed()
        compose.onNodeWithText("01:02:03").assertIsDisplayed()
        compose.onNodeWithContentDescription("BLM-t1", substring = true).assertIsDisplayed()
    }

    @Test
    @Config(qualifiers = "ar-w411dp-h891dp")
    fun `texts are Arabic on an Arabic configuration`() {
        show(ready.copy(countdown = Countdown.Departed))
        compose.onNodeWithText("من Aleppo إلى Damascus").assertIsDisplayed()
        compose.onNodeWithText("انطلقت هذه الرحلة").assertIsDisplayed()
    }

    @Test
    @Config(qualifiers = "ar-w411dp-h891dp")
    fun `the Arabic countdown uses the same digits as the rest of the app`() {
        show(ready.copy(countdown = Countdown.Remaining(3, 4, 5, 6)))
        compose.onNodeWithText("3 ي 04 س 05 د").assertIsDisplayed()
    }

    @Test
    fun `a missing ticket is explained and the screen can be closed`() {
        var closed = false
        show(BoardingPassUiState.NotFound) { closed = true }
        compose.onNodeWithText("This ticket is not saved on this phone").assertIsDisplayed()
        compose.onNodeWithText("Close").performClick()
        assertTrue(closed)
    }
}
