package com.memento.memento

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class BlockerBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val action = intent?.action ?: return
        if (action == Intent.ACTION_BOOT_COMPLETED ||
            action == Intent.ACTION_MY_PACKAGE_REPLACED
        ) {
            AppBlockerStore.recordBlockerEvent(context, "Boot/package recovery: $action")
        }
    }
}
