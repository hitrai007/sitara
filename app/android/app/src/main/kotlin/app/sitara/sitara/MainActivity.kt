package app.sitara.sitara

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // The daily note's channel (4 Dec 2026). Silent on purpose: Sitara's sound is off by default
        // (D32), and a calm app should not chime. People can change it in the phone's settings,
        // where it shows as "Daily note". The server sends every note to this channel id.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel("daily_note", "Daily note", NotificationManager.IMPORTANCE_DEFAULT).apply {
                description = "Your good hour, once a day, at the time you choose"
                setSound(null, null)
                enableVibration(false)
            }
            getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
        }
    }
}
