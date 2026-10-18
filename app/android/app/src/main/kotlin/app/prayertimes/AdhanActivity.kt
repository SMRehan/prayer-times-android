package app.prayertimes

import android.app.Activity
import android.app.KeyguardManager
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Bundle
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import io.flutter.FlutterInjector
import org.json.JSONObject
import java.lang.ref.WeakReference

/** The full-screen adhan alert (FullAlert board): over the lock screen, like an alarm. */
class AdhanActivity : Activity() {
    companion object {
        private val open = mutableListOf<WeakReference<AdhanActivity>>()

        fun showIfPossible(c: Context) {
            // With the screen on and unlocked, Android shows the heads-up instead
            // of the full-screen intent; open the screen ourselves.
            val km = c.getSystemService(KeyguardManager::class.java)
            if (km != null && !km.isKeyguardLocked) {
                runCatching {
                    c.startActivity(Intent(c, AdhanActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                }
            }
        }

        fun finishAll() {
            open.mapNotNull { it.get() }.forEach { it.finish() }
            open.clear()
        }

        private val BG = Color.parseColor("#132923")
        private val INK = Color.parseColor("#EEF3F1")
        private val INK2 = Color.parseColor("#B8C9C2")
        private val WELL = Color.parseColor("#223832")
        private val SIGNAL = Color.parseColor("#EDBB64")
        private val ON_SIGNAL = Color.parseColor("#281D0F")
        private val BTN_INK = Color.parseColor("#0E241E")
    }

    private fun font(name: String): Typeface? = runCatching {
        val key = FlutterInjector.instance().flutterLoader().getLookupKeyForAsset("assets/fonts/$name")
        Typeface.createFromAsset(assets, key)
    }.getOrNull()

    private fun dp(v: Float) = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, v, resources.displayMetrics).toInt()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= 27) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON)
        }
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        window.statusBarColor = BG
        window.navigationBarColor = BG
        open.add(WeakReference(this))
        val e = AdhanService.current
        if (e == null) {
            finish()
            return
        }
        setContentView(build(e))
    }

    private fun build(e: JSONObject): View {
        val data = e.optJSONObject("data") ?: JSONObject()
        val plex = font("IBMPlexSans-Regular.ttf")
        val plexSemi = font("IBMPlexSans-SemiBold.ttf")
        val nastaliq = font("NotoNastaliqUrdu-SemiBold.ttf")

        fun text(s: String?, size: Float, color: Int, face: Typeface?, top: Int = 0) = TextView(this).apply {
            text = s ?: ""
            setTextSize(TypedValue.COMPLEX_UNIT_SP, size)
            setTextColor(color)
            typeface = face
            gravity = Gravity.CENTER
            setPadding(0, dp(top.toFloat()), 0, 0)
            visibility = if (s.isNullOrEmpty()) View.GONE else View.VISIBLE
        }

        fun button(label: String, primary: Boolean, onClick: () -> Unit) = Button(this).apply {
            text = label
            isAllCaps = false
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 17f)
            typeface = plexSemi
            setTextColor(if (primary) BTN_INK else INK)
            background = GradientDrawable().apply {
                cornerRadius = dp(18f).toFloat()
                setColor(if (primary) INK else WELL)
            }
            minHeight = dp(56f)
            stateListAnimator = null
            setOnClickListener { onClick() }
            layoutParams = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT)
                .apply { topMargin = dp(10f) }
        }

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setBackgroundColor(BG)
            setPadding(dp(24f), dp(96f), dp(24f), dp(40f))
        }
        root.addView(text(e.optString("title"), 15f, INK2, plex))
        root.addView(text(data.optString("nameUr"), 72f, INK, nastaliq).apply { textDirection = View.TEXT_DIRECTION_RTL })
        root.addView(text(data.optString("subtitle"), 20f, INK, plexSemi))
        val jamaat = data.optString("jamaatLine").takeIf { it.isNotEmpty() && it != "null" }
        if (jamaat != null) {
            root.addView(text(jamaat, 15f, ON_SIGNAL, plexSemi, top = 12).apply {
                background = GradientDrawable().apply { cornerRadius = dp(999f).toFloat(); setColor(SIGNAL) }
                setPadding(dp(14f), dp(6f), dp(14f), dp(6f))
                layoutParams = LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT)
                    .apply { gravity = Gravity.CENTER_HORIZONTAL; topMargin = dp(12f) }
            })
        }
        root.addView(View(this), LinearLayout.LayoutParams(1, 0, 1f))
        root.addView(text(data.optString("playing"), 15f, INK2, plex))
        root.addView(text(data.optString("soundName").takeIf { it.isNotEmpty() && it != "null" }, 13f, INK2, plex))

        val actions = e.optJSONArray("actions")
        if (actions != null) for (i in 0 until actions.length()) {
            val a = actions.getJSONObject(i)
            val action = a.optString("action")
            root.addView(button(a.optString("label"), primary = i == 0) {
                val intent = Intent(this, ActionReceiver::class.java).setAction(ActionReceiver.ACTION)
                    .putExtra("action", action).putExtra("event", e.toString()).putExtra("notificationId", Notifier.ID_ADHAN)
                sendBroadcast(intent)
                if (action != "stop") finish()
            })
        }
        root.addView(text(data.optString("flipHint").takeIf { it.isNotEmpty() && it != "null" }, 13f, INK2, plex, top = 12))
        return root
    }

    override fun onDestroy() {
        open.removeAll { it.get() == null || it.get() === this }
        super.onDestroy()
    }
}
