package com.autoredial.app.dialer

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.telecom.Call

/**
 * One notification for the current call: a full-screen "incoming call" alert
 * with Answer/Decline, or an ongoing "call in progress" with Hang up.
 */
object CallNotifications {
    private const val INCOMING_CHANNEL = "incoming_calls"
    private const val ONGOING_CHANNEL = "ongoing_calls"
    private const val NOTIFICATION_ID = 1001

    fun update(context: Context) {
        val manager = context.getSystemService(NotificationManager::class.java)
        val call = CallRegistry.primaryCall()
        val state = call?.let { CallRegistry.stateOf(it) } ?: Call.STATE_DISCONNECTED
        if (call == null || state == Call.STATE_DISCONNECTED) {
            manager.cancel(NOTIFICATION_ID)
            return
        }
        createChannels(manager)

        val number = CallDisplay.name(context, call)
        val openScreen = PendingIntent.getActivity(
            context, 0, InCallActivity.intent(context), PendingIntent.FLAG_IMMUTABLE,
        )
        val ringing = state == Call.STATE_RINGING
        // The heads-up alert is only needed when the call screen is not open.
        val alert = ringing && !InCallActivity.isShowing
        val builder = newBuilder(context, if (alert) INCOMING_CHANNEL else ONGOING_CHANNEL)
            .setSmallIcon(android.R.drawable.ic_menu_call)
            .setContentTitle(if (ringing) "Incoming call" else CallDisplay.status(call, state))
            .setContentText(number)
            .setCategory(Notification.CATEGORY_CALL)
            .setOngoing(true)
            .setContentIntent(openScreen)

        if (ringing) {
            val answer = PendingIntent.getActivity(
                context, 1, InCallActivity.intent(context, answer = true), PendingIntent.FLAG_IMMUTABLE,
            )
            if (alert) builder.setFullScreenIntent(openScreen, true)
            builder.addAction(action(context, "Decline", CallActionReceiver.ACTION_DECLINE))
                .addAction(Notification.Action.Builder(null, "Answer", answer).build())
        } else {
            builder.addAction(action(context, "Hang up", CallActionReceiver.ACTION_HANG_UP))
        }
        // Silently dropped if notifications are not allowed; the call screen still opens.
        manager.notify(NOTIFICATION_ID, builder.build())
    }

    fun cancel(context: Context) {
        context.getSystemService(NotificationManager::class.java).cancel(NOTIFICATION_ID)
    }

    private fun action(context: Context, title: String, action: String): Notification.Action {
        val intent = Intent(context, CallActionReceiver::class.java).setAction(action)
        val pending = PendingIntent.getBroadcast(context, action.hashCode(), intent, PendingIntent.FLAG_IMMUTABLE)
        return Notification.Action.Builder(null, title, pending).build()
    }

    private fun newBuilder(context: Context, channel: String): Notification.Builder =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, channel)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context).setPriority(
                if (channel == INCOMING_CHANNEL) Notification.PRIORITY_MAX else Notification.PRIORITY_LOW,
            )
        }

    private fun createChannels(manager: NotificationManager) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        manager.createNotificationChannel(
            NotificationChannel(INCOMING_CHANNEL, "Incoming calls", NotificationManager.IMPORTANCE_HIGH).apply {
                setSound(null, null) // Telecom already plays the ringtone.
            },
        )
        manager.createNotificationChannel(
            NotificationChannel(ONGOING_CHANNEL, "Ongoing calls", NotificationManager.IMPORTANCE_LOW),
        )
    }
}
