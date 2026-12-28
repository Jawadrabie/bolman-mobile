package com.bolman.boardingpass.ui

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Card
import androidx.compose.material3.CenterAlignedTopAppBar
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import com.bolman.boardingpass.R
import com.bolman.boardingpass.domain.Countdown
import com.bolman.boardingpass.domain.formatTripTime

private val lightColors = lightColorScheme(primary = Color(0xFF5146E5))
private val darkColors = darkColorScheme(primary = Color(0xFFB9B4FF))

@Composable
fun BoardingPassTheme(dark: Boolean = isSystemInDarkTheme(), content: @Composable () -> Unit) {
    MaterialTheme(colorScheme = if (dark) darkColors else lightColors, content = content)
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun BoardingPassScreen(state: BoardingPassUiState, onClose: () -> Unit) {
    Scaffold(
        topBar = {
            CenterAlignedTopAppBar(
                title = { Text(stringResource(R.string.bp_title)) },
                navigationIcon = { TextButton(onClose) { Text(stringResource(R.string.bp_close)) } },
            )
        },
    ) { padding ->
        val modifier = Modifier.fillMaxSize().padding(padding)
        when (state) {
            BoardingPassUiState.Loading -> Box(modifier, Alignment.Center) { CircularProgressIndicator() }
            BoardingPassUiState.NotFound -> Box(modifier.padding(24.dp), Alignment.Center) {
                Text(stringResource(R.string.bp_not_found), textAlign = TextAlign.Center)
            }
            is BoardingPassUiState.Ready -> ReadyContent(state, modifier)
        }
    }
}

@Composable
private fun ReadyContent(state: BoardingPassUiState.Ready, modifier: Modifier) {
    LazyColumn(
        modifier = modifier.padding(horizontal = 16.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        item { CountdownText(state.countdown) }
        items(state.passes, key = { it.ticket.ticketId }) { PassCard(it) }
    }
}

@Composable
private fun CountdownText(countdown: Countdown) {
    Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally) {
        when (countdown) {
            Countdown.Departed -> Text(stringResource(R.string.bp_departed), style = MaterialTheme.typography.titleMedium)
            is Countdown.Remaining -> {
                Text(stringResource(R.string.bp_departs_in), style = MaterialTheme.typography.labelLarge)
                Text(
                    text = with(countdown) {
                        if (days > 0) {
                            stringResource(R.string.bp_countdown_days, "$days", twoDigits(hours), twoDigits(minutes))
                        } else {
                            "${twoDigits(hours)}:${twoDigits(minutes)}:${twoDigits(seconds)}"
                        }
                    },
                    style = MaterialTheme.typography.displaySmall,
                    fontWeight = FontWeight.Bold,
                )
            }
        }
    }
}

/** The app always shows digits as 0-9, also in Arabic, where Android would switch to ٠-٩. */
private fun twoDigits(value: Int) = value.toString().padStart(2, '0')

@Composable
private fun PassCard(pass: Pass) {
    val ticket = pass.ticket
    Card(Modifier.widthIn(max = 480.dp).fillMaxWidth()) {
        Column(
            Modifier.padding(20.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            Text(
                stringResource(R.string.bp_route, ticket.origin, ticket.destination),
                modifier = Modifier.semantics { heading() },
                style = MaterialTheme.typography.headlineSmall,
                textAlign = TextAlign.Center,
            )
            ticket.passengerName?.let { Text(it, style = MaterialTheme.typography.titleMedium) }
            QrCode(pass.qr, stringResource(R.string.bp_qr_label, ticket.code))
            Text(ticket.code, style = MaterialTheme.typography.titleMedium)
            Detail(R.string.bp_seats, ticket.seats.joinToString())
            Detail(R.string.bp_departure, formatTripTime(ticket.departureMillis))
            Detail(R.string.bp_company, ticket.companyName)
            ticket.busNumber?.let { Detail(R.string.bp_bus, it) }
        }
    }
}

@Composable
private fun Detail(label: Int, value: String) {
    // Merged, so TalkBack reads "Seats, 10" as one item.
    Row(
        Modifier.fillMaxWidth().semantics(mergeDescendants = true) {},
        horizontalArrangement = Arrangement.SpaceBetween,
    ) {
        Text(stringResource(label), color = MaterialTheme.colorScheme.onSurfaceVariant)
        Text(value, fontWeight = FontWeight.SemiBold)
    }
}

/** Always black on white, also in dark mode: scanners need the contrast. */
@Composable
private fun QrCode(qr: QrMatrix, label: String) {
    Canvas(
        Modifier
            .widthIn(max = 280.dp)
            .fillMaxWidth()
            .aspectRatio(1f)
            .clip(RoundedCornerShape(12.dp))
            .background(Color.White)
            .semantics { contentDescription = label },
    ) {
        // The QR standard asks for a quiet zone of four modules on every side.
        val module = size.width / (qr.size + 8)
        for (y in 0 until qr.size) {
            for (x in 0 until qr.size) {
                if (qr.isDark(x, y)) {
                    // A hair larger than one module, so rounding leaves no white seams.
                    drawRect(Color.Black, Offset((x + 4) * module, (y + 4) * module), Size(module + .5f, module + .5f))
                }
            }
        }
    }
}
