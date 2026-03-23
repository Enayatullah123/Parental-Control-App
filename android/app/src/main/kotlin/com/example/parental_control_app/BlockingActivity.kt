package com.example.parental_control_app

import android.os.Bundle
import androidx.appcompat.app.AppCompatActivity
import android.widget.TextView
import android.widget.Button
import android.view.WindowManager

class BlockingActivity : AppCompatActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        
        // Make this activity appear on top of everything
        window.setFlags(
            WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE,
            WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE
        )
        
        // Simple layout programmatically
        val layout = android.widget.LinearLayout(this).apply {
            orientation = android.widget.LinearLayout.VERTICAL
            setBackgroundColor(android.graphics.Color.parseColor("#1E293B"))
            setPadding(50, 200, 50, 200)
            gravity = android.view.Gravity.CENTER
        }

        val blockedApp = intent.getStringExtra("blocked_app") ?: "This app"
        
        val icon = TextView(this).apply {
            text = "🚫"
            textSize = 64f
            gravity = android.view.Gravity.CENTER
        }

        val title = TextView(this).apply {
            text = "App Blocked"
            textSize = 28f
            setTextColor(android.graphics.Color.WHITE)
            gravity = android.view.Gravity.CENTER
            setPadding(0, 40, 0, 16)
        }

        val message = TextView(this).apply {
            text = "This app has been blocked by parental controls.\n\n$blockedApp"
            textSize = 16f
            setTextColor(android.graphics.Color.parseColor("#94A3B8"))
            gravity = android.view.Gravity.CENTER
            setPadding(0, 0, 0, 60)
        }

        val button = Button(this).apply {
            text = "Go Back"
            setBackgroundColor(android.graphics.Color.parseColor("#6C5CE7"))
            setTextColor(android.graphics.Color.WHITE)
            setPadding(80, 40, 80, 40)
            setOnClickListener {
                finish()
            }
        }

        layout.addView(icon)
        layout.addView(title)
        layout.addView(message)
        layout.addView(button)

        setContentView(layout)
    }
}
