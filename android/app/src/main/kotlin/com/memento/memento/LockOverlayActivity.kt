package com.memento.memento

import android.app.Activity
import android.content.Intent
import android.graphics.Color
import android.os.Bundle
import android.view.Gravity
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView

class LockOverlayActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        renderContent(intent)
    }

    override fun onNewIntent(intent: Intent?) {
        super.onNewIntent(intent)
        if (intent != null) {
            setIntent(intent)
            renderContent(intent)
        }
    }

    private fun renderContent(intent: Intent) {
        val pkg = intent.getStringExtra("packageName") ?: "com.instagram.android"
        val used = intent.getIntExtra("usedMinutes", 45)
        val limit = intent.getIntExtra("limitMinutes", 45)
        val appLabel = when (pkg) {
            "com.instagram.android" -> "Instagram"
            "com.whatsapp" -> "WhatsApp"
            "com.google.android.youtube" -> "YouTube"
            else -> pkg.substringAfterLast('.')
        }

        val layout = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setBackgroundColor(Color.parseColor("#0D0E10"))
            setPadding(48, 48, 48, 48)
        }
        val title = TextView(this).apply {
            text = "$appLabel Locked (${limit}m Cap)"
            textSize = 22f
            setTextColor(Color.parseColor("#F7F5F0"))
            gravity = Gravity.CENTER
        }
        val subtitle = TextView(this).apply {
            text = "Used ${used}m of ${limit}m daily allowance.\nResets at midnight local time."
            textSize = 14f
            setTextColor(Color.parseColor("#E85D2A"))
            gravity = Gravity.CENTER
            setPadding(0, 24, 0, 36)
        }
        val closeBtn = Button(this).apply {
            text = "Return to SignalDesk"
            setOnClickListener {
                val launch = packageManager.getLaunchIntentForPackage(packageName)
                if (launch != null) {
                    launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                    startActivity(launch)
                }
                finish()
            }
        }
        layout.addView(title)
        layout.addView(subtitle)
        layout.addView(closeBtn)
        setContentView(layout)
    }
}
