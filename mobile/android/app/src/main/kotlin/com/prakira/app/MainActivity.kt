package com.prakira.app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.Ringtone
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import androidx.annotation.NonNull
import androidx.core.app.NotificationCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.prakira.app/emergency_alarm"
    private val EMERGENCY_CHANNEL_ID = "prakira_emergency_alerts"
    private var mediaPlayer: MediaPlayer? = null
    private var alarmRingtone: Ringtone? = null
    private var vibrator: Vibrator? = null

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        createNotificationChannel()

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "triggerEmergencyAlarm" -> {
                    val title = call.argument<String>("title") ?: "PERINGATAN DINI BANJIR"
                    val message = call.argument<String>("message") ?: "Status Siaga Banjir: Segera periksa ketinggian air dan lakukan mitigasi!"
                    startAlarmAndVibration(title, message)
                    result.success(true)
                }
                "stopEmergencyAlarm" -> {
                    stopAlarmAndVibration()
                    result.success(true)
                }
                "dialPhoneNumber" -> {
                    val phone = call.argument<String>("phone") ?: "112"
                    try {
                        val intent = Intent(Intent.ACTION_DIAL).apply {
                            data = Uri.parse("tel:$phone")
                        }
                        startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("DIAL_ERROR", e.localizedMessage, null)
                    }
                }
                "openWhatsApp" -> {
                    val number = call.argument<String>("number") ?: ""
                    val message = call.argument<String>("message") ?: ""
                    try {
                        val cleanNumber = number.replace(Regex("[^0-9]"), "")
                        val formattedNumber = if (cleanNumber.startsWith("0")) "62" + cleanNumber.substring(1) else cleanNumber
                        val url = "https://api.whatsapp.com/send?phone=$formattedNumber&text=${Uri.encode(message)}"
                        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url))
                        startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("WA_ERROR", e.localizedMessage, null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val name = "Peringatan Dini Kritis PRAKIRA"
            val descriptionText = "Saluran notifikasi darurat untuk status bahaya dan banjir"
            val importance = NotificationManager.IMPORTANCE_HIGH
            val channel = NotificationChannel(EMERGENCY_CHANNEL_ID, name, importance).apply {
                description = descriptionText
                enableVibration(true)
                vibrationPattern = longArrayOf(0, 600, 150, 600, 150, 1200)
                
                val sirenUri = Uri.parse("android.resource://${packageName}/raw/emergency_siren")
                val audioAttributes = AudioAttributes.Builder()
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .build()
                setSound(sirenUri, audioAttributes)
            }
            val notificationManager: NotificationManager =
                getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            notificationManager.createNotificationChannel(channel)

            val outdoorChannel = NotificationChannel(
                "outdoor_rain",
                "Pengingat Hujan Outdoor",
                NotificationManager.IMPORTANCE_DEFAULT
            ).apply {
                description = "Pengingat satu kali sebelum aktivitas luar ruang Anda"
            }
            notificationManager.createNotificationChannel(outdoorChannel)
        }
    }

    private fun startAlarmAndVibration(title: String, message: String) {
        try {
            // 1. Force Alarm Stream Volume to 100% for Critical Urgency
            val audioManager = getSystemService(Context.AUDIO_SERVICE) as AudioManager
            val maxVolume = audioManager.getStreamMaxVolume(AudioManager.STREAM_ALARM)
            audioManager.setStreamVolume(AudioManager.STREAM_ALARM, maxVolume, 0)

            // 2. Play Emergency High-Urgency Wailing Siren
            try {
                if (mediaPlayer == null) {
                    val sirenResId = resources.getIdentifier("emergency_siren", "raw", packageName)
                    if (sirenResId != 0) {
                        val afd = resources.openRawResourceFd(sirenResId)
                        mediaPlayer = MediaPlayer().apply {
                            setAudioAttributes(
                                AudioAttributes.Builder()
                                    .setUsage(AudioAttributes.USAGE_ALARM)
                                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                                    .setFlags(AudioAttributes.FLAG_AUDIBILITY_ENFORCED)
                                    .build()
                            )
                            setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                            afd.close()
                            isLooping = true
                            prepare()
                        }
                    }
                }
                if (mediaPlayer != null && mediaPlayer?.isPlaying == false) {
                    mediaPlayer?.start()
                }
            } catch (mediaEx: Exception) {
                mediaEx.printStackTrace()
                // Fallback to RingtoneManager with looping if MediaPlayer fails
                try {
                    val alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                        ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)
                    if (alarmRingtone == null && alarmUri != null) {
                        alarmRingtone = RingtoneManager.getRingtone(applicationContext, alarmUri)
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                            alarmRingtone?.isLooping = true
                        }
                    }
                    if (alarmRingtone?.isPlaying == false) {
                        alarmRingtone?.play()
                    }
                } catch (rEx: Exception) {
                    rEx.printStackTrace()
                }
            }

            // 3. Urgent Continuous Siren Waveform Vibration
            vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val vibratorManager = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
                vibratorManager.defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
            }

            // Pattern: [delay, pulse, pause, pulse, pause, long_pulse], repeat from index 0 (non-stop)
            val pattern = longArrayOf(0, 500, 150, 500, 150, 900)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                val effect = VibrationEffect.createWaveform(pattern, 0)
                val attributes = android.os.VibrationAttributes.Builder()
                    .setUsage(android.os.VibrationAttributes.USAGE_ALARM)
                    .build()
                vibrator?.vibrate(effect, attributes)
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val effect = VibrationEffect.createWaveform(pattern, 0)
                val audioAttributes = AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
                @Suppress("DEPRECATION")
                vibrator?.vibrate(effect, audioAttributes)
            } else {
                @Suppress("DEPRECATION")
                vibrator?.vibrate(pattern, 0)
            }

            // 4. Post Notification Heads-Up
            val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val notification = NotificationCompat.Builder(this, EMERGENCY_CHANNEL_ID)
                .setSmallIcon(android.R.drawable.ic_dialog_alert)
                .setContentTitle(title)
                .setContentText(message)
                .setPriority(NotificationCompat.PRIORITY_MAX)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setAutoCancel(true)
                .build()

            notificationManager.notify(999, notification)
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    private fun stopAlarmAndVibration() {
        try {
            if (mediaPlayer?.isPlaying == true) {
                mediaPlayer?.stop()
            }
            mediaPlayer?.release()
            mediaPlayer = null

            if (alarmRingtone?.isPlaying == true) {
                alarmRingtone?.stop()
            }
            alarmRingtone = null

            vibrator?.cancel()
            val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            notificationManager.cancel(999)
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    override fun onDestroy() {
        stopAlarmAndVibration()
        super.onDestroy()
    }
}
