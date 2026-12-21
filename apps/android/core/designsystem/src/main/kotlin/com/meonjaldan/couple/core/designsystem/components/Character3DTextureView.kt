package com.meonjaldan.couple.core.designsystem.components

import android.annotation.SuppressLint
import android.content.Context
import android.graphics.SurfaceTexture
import android.opengl.EGL14
import android.opengl.EGLConfig
import android.opengl.EGLExt
import android.os.Handler
import android.os.HandlerThread
import android.os.SystemClock
import android.view.MotionEvent
import android.view.TextureView
import kotlin.math.min
import kotlin.math.roundToInt

/**
 * 움직임이 있을 때만 그리는 투명 GL 뷰.
 * 씬과 GL은 전용 스레드에서만 다루고, 터치는 그 스레드로 넘긴다.
 */
@SuppressLint("ViewConstructor")
internal class Character3DTextureView(
    context: Context,
    model: Character3DModel,
    private val onReady: () -> Unit,
) : TextureView(context),
    TextureView.SurfaceTextureListener {
    private val thread = HandlerThread("CoupleCharacter3D").apply { start() }
    private val handler = Handler(thread.looper)
    private val scene by lazy(LazyThreadSafetyMode.NONE) { Character3DScene(model) }

    // 아래 값은 렌더 스레드에서만 읽고 쓴다.
    private var surface: EglSurface? = null
    private var renderer: Character3DRenderer? = null
    private var pixels = 0
    private var lastFrameMillis = 0L
    private var isScheduled = false
    private var hasReported = false

    init {
        isOpaque = false
        surfaceTextureListener = this
    }

    override fun onSurfaceTextureAvailable(
        surface: SurfaceTexture,
        width: Int,
        height: Int,
    ) {
        val size = resizeBuffer(surface, width, height)
        handler.post {
            // GL을 쓸 수 없으면 onReady가 불리지 않아 호출처의 PNG가 그대로 남는다.
            runCatching {
                this.surface = EglSurface(surface)
                renderer = Character3DRenderer(scene)
            }.onFailure { releaseGl() }
            pixels = size
            wake()
        }
    }

    override fun onSurfaceTextureSizeChanged(
        surface: SurfaceTexture,
        width: Int,
        height: Int,
    ) {
        val size = resizeBuffer(surface, width, height)
        handler.post {
            pixels = size
            wake()
        }
    }

    /** 렌더 스레드가 GL을 정리한 뒤 직접 해제하도록 `false`를 돌려준다. */
    override fun onSurfaceTextureDestroyed(surface: SurfaceTexture): Boolean {
        val posted =
            handler.post {
                releaseGl()
                surface.release()
            }
        return !posted
    }

    override fun onSurfaceTextureUpdated(surface: SurfaceTexture) = Unit

    fun release() {
        handler.post(::releaseGl)
        thread.quitSafely()
    }

    @SuppressLint("ClickableViewAccessibility")
    override fun onTouchEvent(event: MotionEvent): Boolean {
        if (width == 0 || height == 0) return false
        val x = event.x / width
        val y = event.y / height
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                parent?.requestDisallowInterceptTouchEvent(true)
                onScene { touchBegan(x, y) }
            }

            MotionEvent.ACTION_MOVE -> {
                onScene { touchMoved(x, y) }
            }

            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                parent?.requestDisallowInterceptTouchEvent(false)
                onScene { touchEnded() }
            }
        }
        return true
    }

    private fun onScene(action: Character3DScene.() -> Unit) {
        handler.post {
            scene.action()
            wake()
        }
    }

    /** 털은 1픽셀 선이라 해상도가 너무 높으면 가늘어 보인다. */
    private fun resizeBuffer(
        surface: SurfaceTexture,
        width: Int,
        height: Int,
    ): Int {
        val density = resources.displayMetrics.density
        val scale = min(1f, MAX_PIXEL_SCALE / density)
        val size = min(MAX_PIXELS, (min(width, height) * scale).roundToInt()).coerceAtLeast(1)
        surface.setDefaultBufferSize(size, size)
        return size
    }

    private fun wake() {
        if (isScheduled || renderer == null) return
        isScheduled = true
        lastFrameMillis = SystemClock.uptimeMillis()
        handler.post(::drawFrame)
    }

    private fun drawFrame() {
        isScheduled = false
        val renderer = renderer ?: return
        val surface = surface ?: return
        val now = SystemClock.uptimeMillis()
        val update = scene.advance((now - lastFrameMillis) / 1000f)
        lastFrameMillis = now
        if (update.blanketChanged) renderer.updateBlanket()
        renderer.draw(pixels, pixels)
        // 화면 주사율에 맞춰 기다리므로 별도 타이머가 필요 없다.
        surface.swap()

        if (!hasReported) {
            hasReported = true
            post(onReady)
        }
        if (update.needsNextFrame) {
            isScheduled = true
            handler.post(::drawFrame)
        }
    }

    private fun releaseGl() {
        renderer = null
        surface?.release()
        surface = null
    }

    private class EglSurface(
        texture: SurfaceTexture,
    ) {
        private val display = EGL14.eglGetDisplay(EGL14.EGL_DEFAULT_DISPLAY)
        private val context: android.opengl.EGLContext
        private val surface: android.opengl.EGLSurface

        init {
            check(EGL14.eglInitialize(display, IntArray(2), 0, IntArray(2), 1)) { "EGL 초기화 실패" }
            val config = checkNotNull(chooseConfig(samples = 4) ?: chooseConfig(samples = 0)) { "EGL 설정 없음" }
            context =
                EGL14.eglCreateContext(
                    display,
                    config,
                    EGL14.EGL_NO_CONTEXT,
                    intArrayOf(EGL14.EGL_CONTEXT_CLIENT_VERSION, 3, EGL14.EGL_NONE),
                    0,
                )
            surface = EGL14.eglCreateWindowSurface(display, config, texture, intArrayOf(EGL14.EGL_NONE), 0)
            check(EGL14.eglMakeCurrent(display, surface, surface, context)) { "EGL 컨텍스트 연결 실패" }
        }

        fun swap() {
            EGL14.eglSwapBuffers(display, surface)
        }

        fun release() {
            EGL14.eglMakeCurrent(display, EGL14.EGL_NO_SURFACE, EGL14.EGL_NO_SURFACE, EGL14.EGL_NO_CONTEXT)
            EGL14.eglDestroySurface(display, surface)
            EGL14.eglDestroyContext(display, context)
            // 디스플레이는 앱의 다른 GL 사용처와 공유하므로 종료하지 않는다.
            EGL14.eglReleaseThread()
        }

        private fun chooseConfig(samples: Int): EGLConfig? {
            val attributes =
                intArrayOf(
                    EGL14.EGL_RENDERABLE_TYPE,
                    EGLExt.EGL_OPENGL_ES3_BIT_KHR,
                    EGL14.EGL_RED_SIZE,
                    8,
                    EGL14.EGL_GREEN_SIZE,
                    8,
                    EGL14.EGL_BLUE_SIZE,
                    8,
                    EGL14.EGL_ALPHA_SIZE,
                    8,
                    EGL14.EGL_DEPTH_SIZE,
                    24,
                    EGL14.EGL_SAMPLES,
                    samples,
                    EGL14.EGL_NONE,
                )
            val configs = arrayOfNulls<EGLConfig>(1)
            val found = EGL14.eglChooseConfig(display, attributes, 0, configs, 0, 1, IntArray(1), 0)
            return configs[0].takeIf { found }
        }
    }

    private companion object {
        const val MAX_PIXEL_SCALE = 2.25f
        const val MAX_PIXELS = 940
    }
}
