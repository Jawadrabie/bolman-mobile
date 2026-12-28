package com.bolman.boardingpass

import android.content.Context
import android.content.res.Configuration
import androidx.glance.appwidget.updateAll
import androidx.work.WorkManager
import com.bolman.boardingpass.data.BoardingPassDatabase
import com.bolman.boardingpass.data.TicketRepository
import com.bolman.boardingpass.reminder.WorkManagerReminderScheduler
import com.bolman.boardingpass.widget.NextTripWidget
import java.util.Locale
import kotlinx.coroutines.Dispatchers

/**
 * Hand-written object graph. See docs/adr/0002-native-boarding-pass.md for why
 * this feature does not use Hilt.
 */
class BoardingPassGraph private constructor(context: Context) {
    val now: () -> Long = System::currentTimeMillis

    val tickets = TicketRepository(
        dao = BoardingPassDatabase.open(context).ticketDao(),
        reminders = WorkManagerReminderScheduler(WorkManager.getInstance(context), now),
        widget = { NextTripWidget().updateAll(context) },
        io = Dispatchers.IO,
    )

    companion object {
        @Volatile
        private var instance: BoardingPassGraph? = null

        fun get(context: Context): BoardingPassGraph = instance ?: synchronized(this) {
            instance ?: BoardingPassGraph(context.applicationContext).also { instance = it }
        }
    }
}

/** The app language is chosen inside Flutter and can differ from the phone's. */
internal fun Context.localized(languageTag: String): Context {
    val configuration = Configuration(resources.configuration)
    val locale = Locale.forLanguageTag(languageTag)
    configuration.setLocale(locale)
    configuration.setLayoutDirection(locale)
    return createConfigurationContext(configuration)
}
