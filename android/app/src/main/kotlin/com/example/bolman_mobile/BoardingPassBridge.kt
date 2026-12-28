package com.example.bolman_mobile

import android.app.Activity
import com.bolman.boardingpass.BoardingPassGraph
import com.bolman.boardingpass.domain.BoardingTicket
import com.bolman.boardingpass.ui.BoardingPassActivity
import io.flutter.plugin.common.BinaryMessenger
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.launch

/** Connects the Pigeon interface to the boarding pass module, which knows nothing about Flutter. */
class BoardingPassBridge(private val activity: Activity) : BoardingPassHostApi {
    private val tickets = BoardingPassGraph.get(activity).tickets
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)

    fun attach(messenger: BinaryMessenger) {
        BoardingPassHostApi.setUp(messenger, this)
        SavedBookingIdsStreamHandler.register(messenger, SavedBookings())
    }

    fun detach(messenger: BinaryMessenger) {
        BoardingPassHostApi.setUp(messenger, null)
        scope.cancel()
    }

    override fun saveTickets(bookingId: String, tickets: List<TicketMessage>, callback: (Result<Unit>) -> Unit) =
        reply(callback) { this.tickets.save(bookingId, tickets.map(TicketMessage::toDomain)) }

    override fun removeTickets(bookingId: String, callback: (Result<Unit>) -> Unit) =
        reply(callback) { tickets.remove(bookingId) }

    override fun clearTickets(callback: (Result<Unit>) -> Unit) = reply(callback) { tickets.clear() }

    override fun openBoardingPass(bookingId: String, languageTag: String) =
        activity.startActivity(BoardingPassActivity.intent(activity, bookingId, languageTag))

    private fun reply(callback: (Result<Unit>) -> Unit, action: suspend () -> Unit) {
        scope.launch {
            val result = try {
                action()
                Result.success(Unit)
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                Result.failure(e)
            }
            callback(result)
        }
    }

    private inner class SavedBookings : SavedBookingIdsStreamHandler() {
        private var collection: Job? = null

        override fun onListen(p0: Any?, sink: PigeonEventSink<List<String>>) {
            collection?.cancel()
            collection = scope.launch {
                tickets.observeAll()
                    .map { all -> all.map { it.bookingId }.distinct() }
                    .distinctUntilChanged()
                    .collect(sink::success)
            }
        }

        override fun onCancel(p0: Any?) {
            collection?.cancel()
            collection = null
        }
    }
}

private fun TicketMessage.toDomain() = BoardingTicket(
    ticketId = ticketId,
    bookingId = bookingId,
    qrToken = qrToken,
    code = code,
    passengerName = passengerName,
    seats = seats.map(Long::toInt),
    busNumber = busNumber,
    companyName = companyName,
    origin = origin,
    destination = destination,
    departureMillis = departureMillis,
    languageTag = languageTag,
)
