package com.bolman.boardingpass.reminder

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import androidx.work.CoroutineWorker
import androidx.work.WorkerParameters
import com.bolman.boardingpass.BoardingPassGraph
import com.bolman.boardingpass.R
import com.bolman.boardingpass.domain.formatTripTime
import com.bolman.boardingpass.localized
import com.bolman.boardingpass.ui.BoardingPassActivity

class ReminderWorker(context: Context, params: WorkerParameters) : CoroutineWorker(context, params) {
    override suspend fun doWork(): Result {
        val bookingId = inputData.getString(BOOKING_ID) ?: return Result.failure()
        val graph = BoardingPassGraph.get(applicationContext)
        val ticket = graph.tickets.findBooking(bookingId).firstOrNull() ?: return Result.success()
        // Work can run late in Doze. A reminder for a bus that has left only confuses.
        if (ticket.departureMillis <= graph.now()) return Result.success()
        if (!canNotify()) return Result.success()

        val text = applicationContext.localized(ticket.languageTag)
        val manager = NotificationManagerCompat.from(applicationContext)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(CHANNEL, text.getString(R.string.bp_channel), NotificationManager.IMPORTANCE_HIGH),
            )
        }
        val open = PendingIntent.getActivity(
            applicationContext,
            bookingId.hashCode(),
            BoardingPassActivity.intent(applicationContext, bookingId, ticket.languageTag),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val body = text.getString(
            R.string.bp_reminder_body,
            ticket.origin,
            ticket.destination,
            formatTripTime(ticket.departureMillis),
            ticket.seats.joinToString(),
        )
        val notification = NotificationCompat.Builder(applicationContext, CHANNEL)
            .setSmallIcon(R.drawable.bp_ic_bus)
            .setContentTitle(text.getString(R.string.bp_reminder_title))
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setContentIntent(open)
            .setAutoCancel(true)
            .build()
        try {
            manager.notify(bookingId.hashCode(), notification)
        } catch (_: SecurityException) {
            // The permission was withdrawn between the check and here.
        }
        return Result.success()
    }

    private fun canNotify() = Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
        ContextCompat.checkSelfPermission(applicationContext, Manifest.permission.POST_NOTIFICATIONS) ==
        PackageManager.PERMISSION_GRANTED

    companion object {
        const val BOOKING_ID = "bookingId"
        private const val CHANNEL = "bolman_trip_reminders"
    }
}
