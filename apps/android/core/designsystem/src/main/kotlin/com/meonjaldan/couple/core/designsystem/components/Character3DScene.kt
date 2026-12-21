package com.meonjaldan.couple.core.designsystem.components

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.round
import kotlin.math.roundToInt
import kotlin.math.sin
import kotlin.math.tanh

/**
 * 캐릭터의 카메라·표정·물리 상태와 터치 인터랙션. 렌더러는 이 값을 읽어 그리기만 한다.
 * 좌표계는 원본 메시를 따른다: x 오른쪽, -y 정면, z 위.
 */
internal class Character3DScene(
    val model: Character3DModel,
) {
    class Camera(
        yaw: Float,
        pitch: Float,
    ) {
        val right = floatArrayOf(cos(yaw), sin(yaw), 0f)
        val up = floatArrayOf(-sin(yaw) * sin(pitch), cos(yaw) * sin(pitch), cos(pitch))
        val eye = floatArrayOf(sin(yaw) * cos(pitch), -cos(yaw) * cos(pitch), sin(pitch))

        /** 화면 한 변에 담기는 길이 */
        val span = 756 + 167 * abs(sin(2 * (pitch - REST_PITCH)))

        /** 내려다볼수록 모델을 화면 가운데로 옮기는 기준 높이 */
        val centerHeight = 323.4f - 62 * max(0f, eye[2] - 0.04f)
    }

    class Spring {
        var value = 0f
        var velocity = 0f
        var target = 0f

        /** 4등분 적분. 아직 움직이는 중이면 `true`. */
        fun advance(
            dt: Float,
            stiffness: Float,
            damping: Float,
            tolerance: Float,
            limit: ClosedFloatingPointRange<Float>? = null,
        ): Boolean {
            val h = dt / 4
            repeat(4) {
                velocity += ((target - value) * stiffness - damping * velocity) * h
                value += velocity * h
                if (limit != null && value < limit.start) {
                    value = limit.start
                    velocity *= -0.32f
                } else if (limit != null && value > limit.endInclusive) {
                    value = limit.endInclusive
                    velocity = min(0f, velocity)
                }
            }
            if (abs(velocity) + abs(target - value) > tolerance) return true
            value = target
            velocity = 0f
            return false
        }
    }

    private sealed interface Gesture {
        data object None : Gesture

        data object Rotate : Gesture

        data class Ear(
            val index: Int,
        ) : Gesture

        data object Pillow : Gesture

        data class Blanket(
            val angle: Float,
        ) : Gesture

        /** 코·꼬리·별처럼 누르는 순간 반응이 끝나는 부위 */
        data object Poke : Gesture
    }

    private class Hit(
        val part: Int,
        val x: Float,
        val y: Float,
        val z: Float,
        val u: Float,
        val v: Float,
        val depth: Float,
    )

    class Update(
        val needsNextFrame: Boolean,
        val blanketChanged: Boolean,
    )

    /** [오른쪽 귀, 왼쪽 귀] */
    val ears = listOf(Spring(), Spring())
    val tail = Spring()
    val pillow = Spring()
    var pressX = 0f
        private set
    var pressZ = 110f
        private set
    var gazeX = 0f
        private set
    var gazeZ = 0f
        private set

    /** 코를 누르면 0→1로 눈이 몰린다. */
    var crossEye = 0f
        private set

    val blanketMesh: Character3DMesh get() = blanket.mesh
    val camera: Camera get() = Camera(yaw, pitch)

    private val cloth = Character3DCloth(model.clothSeed, model.isCat)
    private val blanket = Character3DBlanketMesh(cloth)
    private var clothTime = 0f
    private var yaw = 0f
    private var pitch = REST_PITCH
    private var targetYaw = 0f
    private var targetPitch = REST_PITCH
    private var gazeTargetX = 0f
    private var gazeTargetZ = 0f

    private var gesture: Gesture = Gesture.None
    private var startX = 0f
    private var startY = 0f
    private var dragX = 0f
    private var dragY = 0f
    private var startYaw = 0f
    private var startPitch = 0f
    private var pressElapsed = 0f
    private var pillowReleaseDelay = 0f
    private var crossEyeRemaining = 0f
    private var gazeHoldRemaining = 0f

    // region 터치 (뷰 왼쪽 위 0,0 ~ 오른쪽 아래 1,1)

    fun touchBegan(
        x: Float,
        y: Float,
    ) {
        startX = worldX(x)
        startY = worldY(y)
        dragX = 0f
        dragY = 0f
        startYaw = yaw
        startPitch = pitch
        targetYaw = yaw
        targetPitch = pitch
        gesture = Gesture.Rotate
        lookAt(startX, startY)
        pick(startX, startY)?.let(::beginGesture)
    }

    fun touchMoved(
        x: Float,
        y: Float,
    ) {
        val pointX = worldX(x)
        val pointY = worldY(y)
        dragX = pointX - startX
        dragY = pointY - startY
        lookAt(pointX, pointY)

        when (val current = gesture) {
            Gesture.None, Gesture.Poke -> {}

            Gesture.Rotate -> {
                targetYaw = startYaw - dragX * 0.0072f
                targetPitch = (startPitch - dragY * 0.0041f).coerceIn(MIN_PITCH, MAX_PITCH)
            }

            is Gesture.Ear -> {
                val lift = if (current.index == 0) -0.35f else 0.35f
                ears[current.index].target = ((-dragX * cos(yaw) + dragY * lift) * 0.005f).coerceIn(-0.27f, 0.27f)
            }

            Gesture.Pillow -> {
                pick(pointX, pointY)?.takeIf { it.part == Character3DPart.PILLOW }?.let(::setPressPoint)
            }

            is Gesture.Blanket -> {
                cloth.move(
                    outward = dragX * sin(current.angle - yaw) + dragY * sin(pitch) * cos(yaw - current.angle),
                    upward = dragY * cos(pitch),
                )
            }
        }
    }

    fun touchEnded() {
        val current = gesture
        if (current is Gesture.Ear && hypot(dragX, dragY) < 6) twitchEar(current.index)
        if (current == Gesture.Pillow) {
            pillowReleaseDelay = max(0f, MINIMUM_PRESS_SECONDS - pressElapsed)
            if (pillowReleaseDelay == 0f) pillow.target = 0f
        }
        if (current == Gesture.Rotate) {
            // 홈 화면에서는 항상 정면을 보도록 가까운 방향으로 돌아온다.
            targetYaw = round(yaw / TWO_PI) * TWO_PI
        }
        targetPitch = REST_PITCH
        ears.forEach { it.target = 0f }
        cloth.drop()
        gesture = Gesture.None
        gazeHoldRemaining = GAZE_HOLD_SECONDS
    }

    private fun beginGesture(hit: Hit) {
        val isMuzzle = hit.part == Character3DPart.HEAD && hit.y < 0 && hypot(hit.x, hit.z - 294) < 27
        when {
            hit.part == Character3DPart.EAR || hit.part == Character3DPart.INNER_EAR -> {
                gesture = Gesture.Ear(if (hit.x < 0) 0 else 1)
            }

            hit.part == Character3DPart.NOSE || isMuzzle -> {
                gesture = Gesture.Poke
                crossEyeRemaining = CROSS_EYE_SECONDS
                twitchEar(0)
                twitchEar(1)
            }

            hit.part == Character3DPart.TAIL -> {
                gesture = Gesture.Poke
                flickTail()
            }

            hit.part == Character3DPart.STAR -> {
                gesture = Gesture.Poke
                twitchEar(0)
                twitchEar(1)
                if (model.isCat) flickTail()
            }

            hit.part == Character3DPart.PILLOW && hit.y < -145 -> {
                gesture = Gesture.Pillow
                pressElapsed = 0f
                pillowReleaseDelay = 0f
                pillow.target = 1f
                setPressPoint(hit)
            }

            hit.part == Character3DPart.BLANKET -> {
                val column = ((hit.u - 39) / 16.4f).roundToInt().coerceIn(2, 78)
                val row = (hit.v / 11.94f).roundToInt().coerceIn(2, 31)
                if (cloth.grab(row * Character3DCloth.COLUMNS + column)) {
                    gesture = Gesture.Blanket(TWO_PI * column / 80)
                }
            }
        }
    }

    private fun setPressPoint(hit: Hit) {
        pressX = hit.x.coerceIn(-92f, 92f)
        pressZ = hit.z.coerceIn(28f, 171f)
    }

    private fun twitchEar(index: Int) {
        ears[index].velocity = if (index == 0) 4.45f else -4.45f
    }

    private fun flickTail() {
        if (tail.value < 0.04f && abs(tail.velocity) < 0.45f) tail.velocity = 3.2f
    }

    private fun lookAt(
        x: Float,
        y: Float,
    ) {
        gazeTargetX = 12.2f * tanh(x / 147) * cos(yaw)
        gazeTargetZ = 3.5f * tanh(y / 138)
        gazeHoldRemaining = 0f
    }

    // endregion

    // region 시간 진행

    fun advance(elapsed: Float): Update {
        val dt = elapsed.coerceIn(0.001f, 0.045f)
        val timersActive = advanceTimers(dt)
        val cameraMoving = advanceCamera(dt)
        val springsMoving = advanceSprings(dt)
        val eyesMoving = advanceEyes(dt)
        val blanketChanged = advanceCloth(dt)
        return Update(
            needsNextFrame = timersActive || cameraMoving || springsMoving || eyesMoving || cloth.isBusy,
            blanketChanged = blanketChanged,
        )
    }

    private fun advanceTimers(dt: Float): Boolean {
        pressElapsed += dt
        if (pillowReleaseDelay > 0) {
            pillowReleaseDelay -= dt
            if (pillowReleaseDelay <= 0) pillow.target = 0f
        }
        crossEyeRemaining = max(0f, crossEyeRemaining - dt)
        if (gazeHoldRemaining > 0) {
            gazeHoldRemaining -= dt
            if (gazeHoldRemaining <= 0) {
                gazeTargetX = 0f
                gazeTargetZ = 0f
            }
        }
        val pressing = gesture == Gesture.Pillow && pressElapsed < MINIMUM_PRESS_SECONDS
        return pressing || pillowReleaseDelay > 0 || crossEyeRemaining > 0 || gazeHoldRemaining > 0
    }

    private fun advanceCamera(dt: Float): Boolean {
        if (abs(targetYaw - yaw) + abs(targetPitch - pitch) <= 0.0001f) {
            yaw = targetYaw
            pitch = targetPitch
            return false
        }
        val follow = 1 - exp(-dt * 12)
        yaw += (targetYaw - yaw) * follow
        pitch += (targetPitch - pitch) * follow
        return true
    }

    private fun advanceSprings(dt: Float): Boolean {
        var moving = false
        for (ear in ears) {
            val held = ear.target != 0f
            moving = ear.advance(dt, if (held) 550f else 298f, if (held) 37f else 12f, 0.0009f) || moving
        }
        moving = tail.advance(dt, 108f, 9f, 0.0009f, 0f..0.26f) || moving
        val pressed = pillow.target > 0
        return pillow.advance(dt, if (pressed) 410f else 155f, if (pressed) 29f else 16f, 0.003f) || moving
    }

    private fun advanceEyes(dt: Float): Boolean {
        val follow = 1 - exp(-dt * 17)
        val crossTarget = if (crossEyeRemaining > 0) 1f else 0f
        crossEye += (crossTarget - crossEye) * follow
        gazeX += (gazeTargetX - gazeX) * follow
        gazeZ += (gazeTargetZ - gazeZ) * follow
        return abs(crossTarget - crossEye) > 0.003f ||
            max(abs(gazeTargetX - gazeX), abs(gazeTargetZ - gazeZ)) > 0.016f
    }

    private fun advanceCloth(dt: Float): Boolean {
        if (!cloth.isBusy) {
            clothTime = 0f
            return false
        }
        clothTime += dt
        var changed = false
        while (clothTime >= CLOTH_INTERVAL && cloth.isBusy) {
            cloth.step()
            clothTime -= CLOTH_INTERVAL
            changed = true
        }
        if (changed) blanket.update(cloth)
        return changed
    }

    // endregion

    // region 터치한 부위 찾기

    private fun worldX(x: Float): Float = (x - 0.5f) * camera.span

    private fun worldY(y: Float): Float = (0.5f - y) * camera.span

    private fun pick(
        x: Float,
        y: Float,
    ): Hit? {
        val camera = camera
        return listOfNotNull(
            nearestHit(model.mesh, x, y, camera),
            nearestHit(blanket.mesh, x, y, camera),
        ).maxByOrNull { it.depth }
    }

    /** 정사영이라 화면에 투영한 삼각형 안에 점이 들어가는지만 보면 된다. */
    private fun nearestHit(
        mesh: Character3DMesh,
        pointX: Float,
        pointY: Float,
        camera: Camera,
    ): Hit? {
        val vertices = mesh.vertices
        val count = vertices.size / VERTEX_FLOATS
        val screenX = FloatArray(count)
        val screenY = FloatArray(count)
        for (vertex in 0 until count) {
            val i = vertex * VERTEX_FLOATS
            val isStar = vertices[i + 6].toInt() == Character3DPart.STAR
            val x = vertices[i] - if (isStar) 4 else 0
            val y = vertices[i + 1] - if (isStar) 26 else 0
            val z = vertices[i + 2] - (if (isStar) 5 else 0) - camera.centerHeight
            screenX[vertex] = x * camera.right[0] + y * camera.right[1] - pointX
            screenY[vertex] = x * camera.up[0] + y * camera.up[1] + z * camera.up[2] - pointY
        }

        var best: Hit? = null
        for (triangle in mesh.indices.indices step 3) {
            val a = mesh.index(triangle)
            val b = mesh.index(triangle + 1)
            val c = mesh.index(triangle + 2)
            val area =
                (screenX[b] - screenX[a]) * (screenY[c] - screenY[a]) -
                    (screenX[c] - screenX[a]) * (screenY[b] - screenY[a])
            if (abs(area) <= 0.00001f) continue
            val weightA = (screenX[b] * screenY[c] - screenX[c] * screenY[b]) / area
            val weightB = (screenX[c] * screenY[a] - screenX[a] * screenY[c]) / area
            val weightC = 1 - weightA - weightB
            if (min(weightA, min(weightB, weightC)) < -0.0001f) continue

            fun value(field: Int): Float =
                weightA * vertices[a * VERTEX_FLOATS + field] +
                    weightB * vertices[b * VERTEX_FLOATS + field] +
                    weightC * vertices[c * VERTEX_FLOATS + field]
            val x = value(0)
            val y = value(1)
            val z = value(2)
            val depth = x * camera.eye[0] + y * camera.eye[1] + z * camera.eye[2]
            if (best == null || depth > best.depth) {
                best = Hit(value(6).roundToInt(), x, y, z, value(8), value(9), depth)
            }
        }
        return best
    }

    // endregion

    private companion object {
        const val REST_PITCH = 0.04f
        const val MIN_PITCH = -0.11f
        const val MAX_PITCH = 1.14f
        const val TWO_PI = 2 * PI.toFloat()
        const val CLOTH_INTERVAL = 1f / 72
        const val MINIMUM_PRESS_SECONDS = 0.135f
        const val CROSS_EYE_SECONDS = 0.76f
        const val GAZE_HOLD_SECONDS = 0.36f
    }
}
