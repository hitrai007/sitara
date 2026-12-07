package app.sitara.sitara

import android.app.NotificationChannel
import android.app.NotificationManager
import android.media.AudioAttributes
import android.net.Uri
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Flutter's first frame draws the same mark in the same spot (lib/widgets/launch_mark.dart), so
        // drop Android's own exit animation, which would move it (1.0.0).
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            splashScreen.setOnExitAnimationListener { it.remove() }
        }
        // The daily note's channel (4 Dec 2026). It plays Sitara's own soft bowl tone
        // (res/raw/sitara_bowl.ogg, chosen by Hitesh), with no vibration. Android locks a channel's
        // sound once created, so a different tone later needs a new channel id here and in the
        // notify Edge Function. People can change it in the phone's settings ("Daily note").
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel("daily_note", "Daily note", NotificationManager.IMPORTANCE_DEFAULT).apply {
                description = "Your good hour, once a day, at the time you choose"
                val tone = Uri.parse("android.resource://$packageName/${R.raw.sitara_bowl}")
                setSound(tone, AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build())
                enableVibration(false)
            }
            getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
        }
    }
}
