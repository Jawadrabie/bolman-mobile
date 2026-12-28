package com.bolman.boardingpass.reminder

import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.workDataOf
import com.bolman.boardingpass.domain.reminderTimeFor
import java.util.concurrent.TimeUnit

interface ReminderScheduler {
    fun schedule(bookingId: String, departureMillis: Long)

    fun cancel(bookingId: String)
}

class WorkManagerReminderScheduler(
    private val workManager: WorkManager,
    private val now: () -> Long,
) : ReminderScheduler {
    override fun schedule(bookingId: String, departureMillis: Long) {
        val current = now()
        val remindAt = reminderTimeFor(departureMillis, current) ?: return cancel(bookingId)
        val request = OneTimeWorkRequestBuilder<ReminderWorker>()
            .setInitialDelay(remindAt - current, TimeUnit.MILLISECONDS)
            .setInputData(workDataOf(ReminderWorker.BOOKING_ID to bookingId))
            .build()
        // REPLACE moves the reminder when the trip time or the booking changes.
        workManager.enqueueUniqueWork(workName(bookingId), ExistingWorkPolicy.REPLACE, request)
    }

    override fun cancel(bookingId: String) {
        workManager.cancelUniqueWork(workName(bookingId))
    }

    companion object {
        fun workName(bookingId: String) = "boarding-reminder-$bookingId"
    }
}
