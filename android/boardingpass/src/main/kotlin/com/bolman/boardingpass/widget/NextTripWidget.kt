package com.bolman.boardingpass.widget

import android.content.Context
import androidx.compose.runtime.Composable
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.GlanceTheme
import androidx.glance.action.clickable
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.GlanceAppWidgetReceiver
import androidx.glance.appwidget.action.actionStartActivity
import androidx.glance.appwidget.provideContent
import androidx.glance.background
import androidx.glance.layout.Alignment
import androidx.glance.layout.Column
import androidx.glance.layout.fillMaxSize
import androidx.glance.layout.padding
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import androidx.glance.text.TextStyle
import com.bolman.boardingpass.BoardingPassGraph
import com.bolman.boardingpass.R
import com.bolman.boardingpass.domain.BoardingTicket
import com.bolman.boardingpass.domain.formatTripTime
import com.bolman.boardingpass.localized
import com.bolman.boardingpass.ui.BoardingPassActivity

class NextTripWidget : GlanceAppWidget() {
    override suspend fun provideGlance(context: Context, id: GlanceId) {
        val graph = BoardingPassGraph.get(context)
        val next = graph.tickets.next(graph.now())
        provideContent { GlanceTheme { NextTripContent(context, next) } }
    }
}

@Composable
private fun NextTripContent(context: Context, ticket: BoardingTicket?) {
    val base = GlanceModifier.fillMaxSize().background(GlanceTheme.colors.widgetBackground).padding(16.dp)
    val modifier = if (ticket == null) {
        base
    } else {
        base.clickable(
            actionStartActivity(BoardingPassActivity.intent(context, ticket.bookingId, ticket.languageTag)),
        )
    }
    val body = TextStyle(color = GlanceTheme.colors.onSurface, fontSize = 14.sp)
    Column(modifier = modifier, verticalAlignment = Alignment.CenterVertically) {
        if (ticket == null) {
            Text(context.getString(R.string.bp_widget_empty), style = body)
        } else {
            val text = context.localized(ticket.languageTag)
            Text(
                text.getString(R.string.bp_route, ticket.origin, ticket.destination),
                style = body.copy(fontSize = 18.sp, fontWeight = FontWeight.Bold),
                maxLines = 1,
            )
            Text(formatTripTime(ticket.departureMillis), style = body)
            Text("${text.getString(R.string.bp_seats)}: ${ticket.seats.joinToString()}", style = body)
        }
    }
}

class NextTripWidgetReceiver : GlanceAppWidgetReceiver() {
    override val glanceAppWidget: GlanceAppWidget = NextTripWidget()
}
