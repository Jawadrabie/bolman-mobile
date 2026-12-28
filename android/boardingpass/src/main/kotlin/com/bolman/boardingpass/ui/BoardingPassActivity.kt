package com.bolman.boardingpass.ui

import android.Manifest
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.result.contract.ActivityResultContracts
import androidx.activity.viewModels
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.unit.LayoutDirection
import androidx.core.text.layoutDirection
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.initializer
import androidx.lifecycle.viewmodel.viewModelFactory
import com.bolman.boardingpass.BoardingPassGraph
import com.bolman.boardingpass.localized
import java.util.Locale
import kotlinx.coroutines.Dispatchers

class BoardingPassActivity : ComponentActivity() {
    private val viewModel: BoardingPassViewModel by viewModels {
        viewModelFactory {
            initializer {
                val graph = BoardingPassGraph.get(applicationContext)
                BoardingPassViewModel(
                    tickets = graph.tickets.observeBooking(intent.getStringExtra(BOOKING_ID).orEmpty()),
                    now = graph.now,
                    computation = Dispatchers.Default,
                )
            }
        }
    }

    // The ticket works either way; the answer only decides whether reminders show.
    private val askForReminders = registerForActivityResult(ActivityResultContracts.RequestPermission()) {}

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        if (savedInstanceState == null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            askForReminders.launch(Manifest.permission.POST_NOTIFICATIONS)
        }
        val language = intent.getStringExtra(LANGUAGE) ?: Locale.getDefault().toLanguageTag()
        val localized = localized(language)
        val direction = if (Locale.forLanguageTag(language).layoutDirection == android.view.View.LAYOUT_DIRECTION_RTL) {
            LayoutDirection.Rtl
        } else {
            LayoutDirection.Ltr
        }
        setContent {
            CompositionLocalProvider(
                LocalContext provides localized,
                LocalConfiguration provides localized.resources.configuration,
                LocalLayoutDirection provides direction,
            ) {
                val state by viewModel.state.collectAsStateWithLifecycle()
                BoardingPassTheme { BoardingPassScreen(state, onClose = ::finish) }
            }
        }
    }

    override fun onResume() {
        super.onResume()
        setBrightness(WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_FULL)
    }

    override fun onPause() {
        setBrightness(WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE)
        super.onPause()
    }

    private fun setBrightness(value: Float) {
        window.attributes = window.attributes.apply { screenBrightness = value }
    }

    companion object {
        private const val BOOKING_ID = "bookingId"
        private const val LANGUAGE = "language"

        fun intent(context: Context, bookingId: String, languageTag: String): Intent =
            Intent(context, BoardingPassActivity::class.java)
                .putExtra(BOOKING_ID, bookingId)
                .putExtra(LANGUAGE, languageTag)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
    }
}
