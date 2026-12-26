package com.twinfang.sejongcampus

import android.content.Context
import android.content.pm.PackageManager
import android.graphics.BitmapFactory
import android.view.View
import androidx.lifecycle.DefaultLifecycleObserver
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleOwner
import com.kakao.vectormap.KakaoMap
import com.kakao.vectormap.KakaoMapReadyCallback
import com.kakao.vectormap.KakaoMapSdk
import com.kakao.vectormap.LatLng
import com.kakao.vectormap.MapLifeCycleCallback
import com.kakao.vectormap.MapView
import com.kakao.vectormap.camera.CameraUpdateFactory
import com.kakao.vectormap.label.LabelOptions
import com.kakao.vectormap.label.LabelStyle
import com.kakao.vectormap.label.LabelStyles
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

private const val NAME = "sejongcampus/kakao_map"

/** 가게 화면의 카카오맵을 Flutter에 잇는다. */
fun registerKakaoMap(engine: FlutterEngine, activity: Context, lifecycle: Lifecycle) {
    val messenger = engine.dartExecutor.binaryMessenger
    MethodChannel(messenger, NAME).setMethodCallHandler { call, result ->
        if (call.method == "isAvailable") result.success(isKakaoMapAvailable(activity.applicationContext)) else result.notImplemented()
    }
    engine.platformViewsController.registry.registerViewFactory(NAME, object : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
        override fun create(context: Context, viewId: Int, args: Any?): PlatformView =
            KakaoMapView(context, MethodChannel(messenger, "$NAME/$viewId"), args as Map<*, *>, lifecycle)
    })
}

/** 키가 없거나 SDK가 지원하지 않는 CPU(x86 에뮬레이터)면 거짓이다. 그런 곳에서 지도를 만들면 앱이 죽는다. */
private fun isKakaoMapAvailable(context: Context): Boolean {
    if (KakaoMapSdk.isInitialized()) return true
    val key = context.packageManager.getApplicationInfo(context.packageName, PackageManager.GET_META_DATA)
        .metaData.getString("${context.packageName}.KAKAO_NATIVE_APP_KEY")
    if (key.isNullOrEmpty()) return false
    return try {
        System.loadLibrary("K3fAndroid")
        KakaoMapSdk.init(context, key)
        true
    } catch (_: UnsatisfiedLinkError) {
        false
    }
}

/** 핀 하나가 있는 지도. 핀의 그림과 위치는 이 화면의 메모리에만 있다. */
private class KakaoMapView(
    context: Context,
    private val channel: MethodChannel,
    args: Map<*, *>,
    private val lifecycle: Lifecycle,
) : PlatformView, DefaultLifecycleObserver {
    private val view = MapView(context)
    private val at = LatLng.from(args["latitude"] as Double, args["longitude"] as Double)
    private val level = args["level"] as Int
    private val pin = args["pin"] as ByteArray
    private var map: KakaoMap? = null

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "zoomIn" -> map?.moveCamera(CameraUpdateFactory.zoomIn())
                "zoomOut" -> map?.moveCamera(CameraUpdateFactory.zoomOut())
                else -> return@setMethodCallHandler result.notImplemented()
            }
            result.success(null)
        }
        view.start(
            object : MapLifeCycleCallback() {
                override fun onMapDestroy() {}

                override fun onMapError(error: Exception) {
                    view.post { channel.invokeMethod("failed", null) }
                }
            },
            object : KakaoMapReadyCallback() {
                override fun getPosition() = at

                override fun getZoomLevel() = level

                override fun onMapReady(map: KakaoMap) {
                    this@KakaoMapView.map = map
                    showPin(map)
                }
            },
        )
        // 이미 보이는 화면이면 붙이는 즉시 onResume이 온다
        lifecycle.addObserver(this)
    }

    private fun showPin(map: KakaoMap) {
        val labels = map.labelManager ?: return
        val image = BitmapFactory.decodeByteArray(pin, 0, pin.size)
        // 그림의 아래 끝이 가게의 자리다. 이미 화면의 배율에 맞춘 그림이라 다시 키우지 않는다
        val style = LabelStyle.from(image).setAnchorPoint(.5f, 1f).setApplyDpScale(false)
        labels.layer?.addLabel(LabelOptions.from(at).setStyles(LabelStyles.from(style)))
    }

    override fun getView(): View = view

    override fun onResume(owner: LifecycleOwner) = view.resume()

    override fun onPause(owner: LifecycleOwner) = view.pause()

    override fun dispose() {
        lifecycle.removeObserver(this)
        channel.setMethodCallHandler(null)
        map = null
        view.finish()
    }
}
