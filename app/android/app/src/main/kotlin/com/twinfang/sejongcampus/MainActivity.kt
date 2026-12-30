package com.twinfang.sejongcampus

import android.app.KeyguardManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.ClipData
import android.content.ComponentName
import android.content.ContentValues
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.SoundPool
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.os.PowerManager
import android.provider.MediaStore
import android.print.PrintAttributes
import android.print.PrintManager
import android.provider.Settings
import android.view.WindowManager
import android.view.WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_FULL
import android.view.WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE
import androidx.core.content.FileProvider
import io.flutter.FlutterInjector
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.IOException
import kotlin.concurrent.thread

private const val QUIET_CHANNEL = "QUIET"
private const val STUDY_CHANNEL = "STUDY_RUNNING"
private const val STUDY_NOTIFICATION = 1
// 사진첩에서 결과 이미지가 모이는 앨범
private const val ALBUM = "세종캠퍼스"
private const val SCHOOL_APP = "kr.ac.sejong.smartcampus"
private val AVATARS = listOf("GATE", "S", "E", "J", "O", "N", "G")

// 얼굴과 지문 확인(local_auth)이 FragmentActivity에서만 뜬다
class MainActivity : FlutterFragmentActivity() {
    private var isBright = false
    private var isAwake = false

    // 앱이 답을 기다리며 연 시스템 화면(사진 고르기, 휴대폰 암호, 인쇄)이 위에 있는지. 돌아오면 푼다
    private var isWaiting = false

    // 미니게임의 짧은 소리. 소리를 처음 켤 때 만든다
    private var soundPool: SoundPool? = null
    private val sounds = mutableMapOf<String, Int>()

    // activity-alias로 켜면 alias의 meta-data를 읽어서 비어 있으므로, 항상 이 화면의 값을 읽는다
    override fun getMetaData(): Bundle? = packageManager
        .getActivityInfo(ComponentName(this, MainActivity::class.java), PackageManager.GET_META_DATA)
        .metaData

    // 꺼졌던 앱을 최근 앱에서 다시 열면 처음에 켠 초대 링크가 또 와서, 닫은 초대가 다시 열린다
    override fun onCreate(savedInstanceState: Bundle?) {
        val isFromHistory = intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        if (savedInstanceState != null || isFromHistory) intent.data = null
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        registerKakaoMap(flutterEngine, this, lifecycle)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sejongcampus/app_icon")
            .setMethodCallHandler { call, result ->
                val avatar = call.arguments as? String
                if (call.method != "set" || avatar == null || avatar !in AVATARS) {
                    result.notImplemented()
                } else {
                    setAppIcon(avatar)
                    result.success(null)
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sejongcampus/school_app")
            .setMethodCallHandler { call, result ->
                if (call.method != "open") {
                    result.notImplemented()
                } else {
                    val launch = packageManager.getLaunchIntentForPackage(SCHOOL_APP)
                    launch?.let(::startActivity)
                    result.success(launch != null)
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sejongcampus/device")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "name" -> result.success("${Build.MODEL} (Android ${Build.VERSION.RELEASE})")
                    "openSettings" -> {
                        startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", packageName, null)))
                        result.success(null)
                    }
                    "openSecuritySettings" -> {
                        startActivity(Intent(Settings.ACTION_SECURITY_SETTINGS))
                        result.success(null)
                    }
                    // 최근 앱 화면에 관리 내용이 보이지 않게 한다. 화면 캡처는 막지 않는다
                    "setRecentsVisible" -> {
                        setRecentsScreenshotEnabled(call.arguments as Boolean)
                        result.success(null)
                    }
                    "setBright" -> {
                        setBright(call.arguments as Boolean)
                        result.success(null)
                    }
                    "setAwake" -> {
                        isAwake = call.arguments as Boolean
                        keepScreenOn()
                        result.success(null)
                    }
                    "hasLeft" -> result.success(hasLeft())
                    "loadSounds" -> try {
                        loadSounds(call.arguments<List<String>>()!!)
                        result.success(null)
                    } catch (error: IOException) {
                        result.error("LOAD_SOUNDS_FAILED", error.message, null)
                    }
                    "playSound" -> {
                        playSound(call.arguments as String)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sejongcampus/share")
            .setMethodCallHandler { call, result ->
                val text = call.arguments as? String
                if (call.method != "text" || text == null) {
                    result.notImplemented()
                } else {
                    val send = Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, text)
                    startActivity(Intent.createChooser(send, null))
                    result.success(null)
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sejongcampus/document")
            .setMethodCallHandler { call, result ->
                val name = call.argument<String>("name")
                val pdf = call.argument<ByteArray>("pdf")
                if (name == null || pdf == null) return@setMethodCallHandler result.notImplemented()
                when (call.method) {
                    "print" -> {
                        val paper = PrintAttributes.Builder().setMediaSize(PrintAttributes.MediaSize.ISO_A4).build()
                        getSystemService(PrintManager::class.java).print(name, PdfPrintAdapter(name, pdf), paper)
                        isWaiting = true
                        result.success(null)
                    }
                    "share" -> try {
                        sharePdf(name, pdf)
                        result.success(null)
                    } catch (error: IOException) {
                        result.error("SHARE_FAILED", error.message, null)
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sejongcampus/photo")
            .setMethodCallHandler { call, result ->
                val png = call.arguments as? ByteArray
                when {
                    png == null -> result.notImplemented()
                    call.method == "toJpeg" -> thread {
                        val jpeg = toJpeg(png)
                        runOnUiThread {
                            if (jpeg == null) result.error("TO_JPEG_FAILED", null, null) else result.success(jpeg)
                        }
                    }
                    call.method == "save" -> thread {
                        val isSaved = savePhoto(png)
                        runOnUiThread {
                            if (isSaved) result.success(null) else result.error("SAVE_FAILED", null, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sejongcampus/notifications")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "setChannels" -> {
                        setChannels(call.arguments as Map<*, *>)
                        result.success(null)
                    }
                    "showStudyTime" -> {
                        showStudyTime(call.argument<Number>("startedAt")!!.toLong(), call.argument<Number>("timeout")!!.toLong())
                        result.success(null)
                    }
                    "hideStudyTime" -> {
                        getSystemService(NotificationManager::class.java).cancel(STUDY_NOTIFICATION)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    @Deprecated("Deprecated in Java")
    override fun startActivityForResult(intent: Intent, requestCode: Int, options: Bundle?) {
        super.startActivityForResult(intent, requestCode, options)
        // 답을 기다리지 않고 연 화면(다른 앱, 브라우저)은 음수다
        if (requestCode >= 0) isWaiting = true
    }

    override fun onResume() {
        super.onResume()
        isWaiting = false
    }

    // 화면이 완전히 가려진 뒤에 묻는다. 화면을 끄거나 잠근 것, 통화 화면은 다른 앱으로 나간 것이 아니다
    private fun hasLeft(): Boolean {
        val isCalling = getSystemService(AudioManager::class.java).mode in
            listOf(AudioManager.MODE_RINGTONE, AudioManager.MODE_IN_CALL, AudioManager.MODE_IN_COMMUNICATION)
        return !isWaiting && !isCalling && getSystemService(PowerManager::class.java).isInteractive &&
            !getSystemService(KeyguardManager::class.java).isKeyguardLocked
    }

    // 받는 앱이 나중에 읽을 수 있어 바로 지우지 않고, 다음에 공유할 때 지운다
    private fun sharePdf(name: String, pdf: ByteArray) {
        val folder = File(cacheDir, "shared").apply { deleteRecursively(); mkdirs() }
        val file = File(folder, name).apply { writeBytes(pdf) }
        val uri = FileProvider.getUriForFile(this, "$packageName.files", file)
        val send = Intent(Intent.ACTION_SEND).setType("application/pdf").putExtra(Intent.EXTRA_STREAM, uri)
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        // 공유 창의 미리 보기도 파일을 읽는다
        send.clipData = ClipData.newRawUri(name, uri)
        startActivity(Intent.createChooser(send, null))
    }

    // 이 창에만 걸려서 휴대폰의 밝기 설정은 바뀌지 않는다
    private fun setBright(isOn: Boolean) {
        isBright = isOn
        keepScreenOn()
        window.attributes = window.attributes.apply {
            screenBrightness = if (isOn) BRIGHTNESS_OVERRIDE_FULL else BRIGHTNESS_OVERRIDE_NONE
        }
    }

    private fun keepScreenOn() {
        val flag = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
        if (isBright || isAwake) window.addFlags(flag) else window.clearFlags(flag)
    }

    override fun onDestroy() {
        soundPool?.release()
        super.onDestroy()
    }

    // 오디오 포커스를 얻지 않아 듣던 음악이 끊기지 않는다
    private fun loadSounds(assets: List<String>) {
        val pool = soundPool ?: SoundPool.Builder()
            .setMaxStreams(4)
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_GAME)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build(),
            )
            .build()
            .also { soundPool = it }
        val loader = FlutterInjector.instance().flutterLoader()
        (assets - sounds.keys).forEach { asset ->
            sounds[asset] = this.assets.openFd(loader.getLookupKeyForAsset(asset)).use { pool.load(it, 1) }
        }
    }

    // 게임 소리는 미디어 음량을 써서 무음과 진동에서도 난다. 직접 막는다
    private fun playSound(asset: String) {
        if (getSystemService(AudioManager::class.java).ringerMode != AudioManager.RINGER_MODE_NORMAL) return
        sounds[asset]?.let { soundPool?.play(it, 1f, 1f, 0, 0, 1f) }
    }

    // Android 10부터 앱이 만든 사진은 권한 없이 사진첩에 넣을 수 있다
    private fun savePhoto(png: ByteArray): Boolean {
        val values = ContentValues().apply {
            put(MediaStore.Images.Media.DISPLAY_NAME, "$ALBUM ${System.currentTimeMillis()}.png")
            put(MediaStore.Images.Media.MIME_TYPE, "image/png")
            put(MediaStore.Images.Media.RELATIVE_PATH, "${Environment.DIRECTORY_PICTURES}/$ALBUM")
            put(MediaStore.Images.Media.IS_PENDING, 1)
        }
        return try {
            val uri = contentResolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values) ?: return false
            try {
                contentResolver.openOutputStream(uri).use { (it ?: throw IOException()).write(png) }
                contentResolver.update(uri, ContentValues().apply { put(MediaStore.Images.Media.IS_PENDING, 0) }, null, null)
                true
            } catch (error: IOException) {
                // 저장 공간이 모자라면 쓰다 만 사진을 지운다
                contentResolver.delete(uri, null, null)
                false
            }
        } catch (error: IllegalStateException) {
            // 저장소를 쓸 수 없는 상태다
            false
        }
    }

    private fun toJpeg(png: ByteArray): ByteArray? {
        val bitmap = BitmapFactory.decodeByteArray(png, 0, png.size) ?: return null
        val output = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.JPEG, 85, output)
        bitmap.recycle()
        return output.toByteArray()
    }

    // 이름은 서버가 보내는 채널과 같다
    private fun setChannels(labels: Map<*, *>) {
        val channels = labels.map { (id, name) ->
            NotificationChannel(id as String, name as String, NotificationManager.IMPORTANCE_DEFAULT)
        }
        val quiet = NotificationChannel(QUIET_CHANNEL, "소리 없이 받는 알림", NotificationManager.IMPORTANCE_LOW)
        getSystemService(NotificationManager::class.java).createNotificationChannels(channels + quiet)
    }

    // 흐르는 시간과 사라지는 때를 시스템에 맡겨 앱이 꺼져 있어도 맞다. 알림 권한이 없으면 시스템이 띄우지 않는다
    private fun showStudyTime(startedAt: Long, timeout: Long) {
        val manager = getSystemService(NotificationManager::class.java)
        // 중요도가 낮으면 잠금화면에서 숨기는 휴대폰이 있어, 보통으로 두고 소리와 진동을 뺀다
        val channel = NotificationChannel(STUDY_CHANNEL, "공부 중인 시간", NotificationManager.IMPORTANCE_DEFAULT)
        channel.setSound(null, null)
        channel.enableVibration(false)
        manager.createNotificationChannel(channel)
        val open = Intent(Intent.ACTION_VIEW, Uri.parse("sejongcampus://open/study-timer"), this, MainActivity::class.java)
        manager.notify(
            STUDY_NOTIFICATION,
            Notification.Builder(this, STUDY_CHANNEL)
                .setSmallIcon(R.drawable.ic_stat_notification)
                .setColor(getColor(R.color.notification_accent))
                .setContentTitle("공부 중")
                .setWhen(startedAt)
                .setShowWhen(true)
                .setUsesChronometer(true)
                .setTimeoutAfter(timeout)
                .setOngoing(true)
                .setOnlyAlertOnce(true)
                .setCategory(Notification.CATEGORY_STOPWATCH)
                .setVisibility(Notification.VISIBILITY_PUBLIC)
                .setContentIntent(PendingIntent.getActivity(this, 0, open, PendingIntent.FLAG_IMMUTABLE))
                .build(),
        )
    }

    private fun alias(avatar: String) = ComponentName(this, "${javaClass.`package`!!.name}.AppIcon_$avatar")

    private fun setAppIcon(target: String) {
        val state = packageManager.getComponentEnabledSetting(alias(target))
        // 이미 그 아이콘이면 건드리지 않는다 (바꾸면 최근 앱에서 사라질 수 있다)
        if (state == PackageManager.COMPONENT_ENABLED_STATE_ENABLED ||
            (state == PackageManager.COMPONENT_ENABLED_STATE_DEFAULT && target == AVATARS.first())
        ) {
            return
        }
        // 켠 다음에 끈다: 런처 아이콘이 하나도 없는 순간이 없게
        setEnabled(target, PackageManager.COMPONENT_ENABLED_STATE_ENABLED)
        (AVATARS - target).forEach { setEnabled(it, PackageManager.COMPONENT_ENABLED_STATE_DISABLED) }
    }

    private fun setEnabled(avatar: String, state: Int) =
        packageManager.setComponentEnabledSetting(alias(avatar), state, PackageManager.DONT_KILL_APP)
}
