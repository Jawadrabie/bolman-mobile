package com.bolman.boardingpass.domain

/**
 * Only what the driver and the passenger need to see. National ID and phone
 * number are deliberately left out, because this is stored on the device.
 */
data class BoardingTicket(
    val ticketId: String,
    val bookingId: String,
    val qrToken: String,
    val code: String,
    val passengerName: String?,
    val seats: List<Int>,
    val busNumber: String?,
    val companyName: String,
    val origin: String,
    val destination: String,
    val departureMillis: Long,
    val languageTag: String,
)
