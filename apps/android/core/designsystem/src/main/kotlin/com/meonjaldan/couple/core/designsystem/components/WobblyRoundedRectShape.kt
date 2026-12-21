package com.meonjaldan.couple.core.designsystem.components

import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Outline
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.cos
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

/**
 * Figma `Texture` 이펙트의 손그림 울퉁불퉁한 테두리를 결정적(deterministic) 경로로 재현하는 둥근 사각형 Shape.
 */
data class WobblyRoundedRectShape(
    private val cornerRadius: Dp,
    private val amplitude: Dp = 1.dp,
    private val wavelength: Dp = 6.5.dp,
    private val seed: Float = 1.3f,
) : Shape {
    override fun createOutline(
        size: Size,
        layoutDirection: LayoutDirection,
        density: Density,
    ): Outline {
        if (size.width <= 0f || size.height <= 0f) {
            return Outline.Generic(Path())
        }

        val radiusPx =
            with(density) {
                cornerRadius.toPx().coerceIn(0f, min(size.width, size.height) / 2f)
            }
        val ampPx = with(density) { amplitude.toPx() }
        val wavePx = with(density) { max(wavelength.toPx(), 1f) }
        val stepPx = with(density) { 2.5.dp.toPx() }

        val points = samplePerimeter(size.width, size.height, radiusPx, ampPx, wavePx, stepPx)
        val path = Path()
        if (points.size >= 3) {
            val count = points.size
            val firstMid = midpoint(points[count - 1], points[0])
            path.moveTo(firstMid.x, firstMid.y)
            for (i in 0 until count) {
                val curr = points[i]
                val next = points[(i + 1) % count]
                val mid = midpoint(curr, next)
                path.quadraticTo(curr.x, curr.y, mid.x, mid.y)
            }
            path.close()
        }
        return Outline.Generic(path)
    }

    private fun samplePerimeter(
        width: Float,
        height: Float,
        r: Float,
        ampPx: Float,
        wavePx: Float,
        stepPx: Float,
    ): List<Offset> {
        val points = ArrayList<Offset>()
        var distance = 0f

        fun appendDisplaced(
            x: Float,
            y: Float,
            nx: Float,
            ny: Float,
        ) {
            val phase = (distance / wavePx) * (2.0 * PI)
            val wobble =
                ampPx *
                    (
                        0.55 * sin(phase + seed) +
                            0.30 * sin(phase * 2.37 + seed * 1.7) +
                            0.15 * cos(phase * 4.13 + seed * 2.9)
                    ).toFloat()
            points.add(Offset(x + nx * wobble, y + ny * wobble))
        }

        fun appendLine(
            x1: Float,
            y1: Float,
            x2: Float,
            y2: Float,
            nx: Float,
            ny: Float,
        ) {
            val length = hypot(x2 - x1, y2 - y1)
            if (length <= 0f) return
            val segments = max(1, ceil(length / stepPx).toInt())
            for (i in 0 until segments) {
                val t = i.toFloat() / segments
                appendDisplaced(x1 + (x2 - x1) * t, y1 + (y2 - y1) * t, nx, ny)
                distance += length / segments
            }
        }

        fun appendArc(
            cx: Float,
            cy: Float,
            startAngle: Double,
            endAngle: Double,
        ) {
            val arcLength = (abs(endAngle - startAngle) * r).toFloat()
            if (arcLength <= 0f) return
            val segments = max(2, ceil(arcLength / stepPx).toInt())
            for (i in 0 until segments) {
                val t = i.toDouble() / segments
                val angle = startAngle + (endAngle - startAngle) * t
                val nx = cos(angle).toFloat()
                val ny = sin(angle).toFloat()
                appendDisplaced(cx + nx * r, cy + ny * r, nx, ny)
                distance += arcLength / segments
            }
        }

        appendLine(r, 0f, width - r, 0f, 0f, -1f)
        appendArc(width - r, r, -PI / 2.0, 0.0)
        appendLine(width, r, width, height - r, 1f, 0f)
        appendArc(width - r, height - r, 0.0, PI / 2.0)
        appendLine(width - r, height, r, height, 0f, 1f)
        appendArc(r, height - r, PI / 2.0, PI)
        appendLine(0f, height - r, 0f, r, -1f, 0f)
        appendArc(r, r, PI, 1.5 * PI)

        return points
    }

    private fun midpoint(
        a: Offset,
        b: Offset,
    ): Offset = Offset((a.x + b.x) / 2f, (a.y + b.y) / 2f)
}
