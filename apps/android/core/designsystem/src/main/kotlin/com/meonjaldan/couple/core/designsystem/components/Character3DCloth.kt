package com.meonjaldan.couple.core.designsystem.components

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.math.sqrt

/** 담요 천 시뮬레이션. 81×32 격자를 거리 제약으로 묶고 몸·팔·다리·바닥과 충돌시킨다. */
internal class Character3DCloth(
    seed: FloatArray,
    private val isCat: Boolean,
) {
    private class GrabbedNode(
        val index: Int,
        val radiusOffset: Float,
        val heightOffset: Float,
        val weight: Float,
    )

    private class Grab(
        val node: Int,
        val radius: Float,
        val height: Float,
        val patch: List<GrabbedNode>,
    ) {
        var targetRadius = radius + 4
        var targetHeight = height + 12
    }

    val positions: FloatArray = seed.copyOf()
    var isBusy = false
        private set

    private val previous: FloatArray
    private val restPositions = seed.copyOf()
    private val directionX = FloatArray(COLUMNS) { sin(PI * 2 * (it % 80) / 80).toFloat() }
    private val directionY = FloatArray(COLUMNS) { -cos(PI * 2 * (it % 80) / 80).toFloat() }

    /** 목둘레 두 줄과 이음새는 고정한다. */
    private val isPinned =
        BooleanArray(NODE_COUNT) {
            it < COLUMNS * 2 || it % COLUMNS == 0 || it % COLUMNS == COLUMNS - 1
        }
    private val radius = FloatArray(NODE_COUNT)
    private val minRadius = FloatArray(NODE_COUNT)
    private val contactDamping = FloatArray(NODE_COUNT) { FREE_DAMPING }

    private var linkCount = 0
    private val linkNodes = IntArray(MAX_LINKS * 2)
    private val linkLengths = FloatArray(MAX_LINKS)
    private val linkStiffness = FloatArray(MAX_LINKS)

    private val levels = FloatArray(ROWS)
    private val levelSizes = IntArray(ROWS)

    private var grabbed: Grab? = null
    private var stepCount = 0
    private var stillCount = 0

    init {
        require(seed.size == NODE_COUNT * 3)
        makeLinks()
        resolveCollisions()
        previous = positions.copyOf()
    }

    /** 노드를 잡는다. 고정된 노드는 잡을 수 없다. */
    fun grab(node: Int): Boolean {
        if (isPinned[node]) return false
        val origin = node * 3
        val height = positions[origin + 2]
        val patch =
            (0 until NODE_COUNT).mapNotNull { index ->
                val isNear =
                    !isPinned[index] &&
                        abs(index % COLUMNS - node % COLUMNS) <= 3 &&
                        abs(index - node) <= 5 * COLUMNS
                if (!isNear) return@mapNotNull null
                val distance = distance(index, node)
                if (distance >= 81) return@mapNotNull null
                val falloff = 1 - distance / 83
                GrabbedNode(
                    index = index,
                    radiusOffset = radius[index] - radius[node],
                    heightOffset = positions[index * 3 + 2] - height,
                    weight = 0.89f * falloff * falloff,
                )
            }
        grabbed = Grab(node, radius[node], height, patch)
        isBusy = true
        stepCount = 0
        stillCount = 0
        return true
    }

    fun move(
        outward: Float,
        upward: Float,
    ) {
        val grab = grabbed ?: return
        grab.targetRadius =
            min(max(grab.radius + outward + max(0f, upward) * 0.24f, max(145f, grab.radius - 64)), 344f)
        grab.targetHeight = min(max(grab.height + upward, FLOOR_HEIGHT), min(grab.height + 163, 233f))
    }

    fun drop() {
        grabbed = null
        stepCount = 0
        stillCount = 0
    }

    fun step() {
        if (!isBusy) return
        integrate()

        val grab = grabbed
        var targetRadius = 0f
        var targetHeight = 0f
        if (grab != null) {
            val currentRadius = radius[grab.node]
            val currentHeight = positions[grab.node * 3 + 2]
            targetRadius = currentRadius + (grab.targetRadius - currentRadius).coerceIn(-11f, 11f)
            targetHeight = currentHeight + (grab.targetHeight - currentHeight).coerceIn(-10f, 10f)
        }
        for (pass in 0 until SOLVER_PASSES) {
            if (grab != null) pull(grab, targetRadius, targetHeight)
            solveLinks(reversed = (pass + stepCount) % 2 == 1)
            resolveCollisions()
        }
        updateSettling()
    }

    private fun reset() {
        restPositions.copyInto(positions)
        grabbed = null
        isBusy = false
        resolveCollisions()
        positions.copyInto(previous)
    }

    private fun integrate() {
        for (node in COLUMNS * 2 until NODE_COUNT) {
            if (isPinned[node]) continue
            for (i in node * 3 until node * 3 + 3) {
                val current = positions[i]
                positions[i] += ((current - previous[i]) * contactDamping[node]).coerceIn(-5.4f, 5.4f)
                previous[i] = current
            }
            positions[node * 3 + 2] -= 0.54f
        }
    }

    private fun pull(
        grab: Grab,
        targetRadius: Float,
        targetHeight: Float,
    ) {
        for (node in grab.patch) {
            val i = node.index * 3
            val column = node.index % COLUMNS
            val reach = targetRadius + node.radiusOffset
            positions[i] += (reach * directionX[column] - positions[i]) * node.weight
            positions[i + 1] += (reach * directionY[column] - positions[i + 1]) * node.weight
            positions[i + 2] += (targetHeight + node.heightOffset - positions[i + 2]) * node.weight
        }
    }

    private fun updateSettling() {
        var energy = 0f
        for (i in positions.indices) {
            val delta = positions[i] - previous[i]
            energy += delta * delta
        }
        if (!energy.isFinite()) {
            reset()
            return
        }
        stepCount += 1
        stillCount = if (energy / NODE_COUNT < 0.022f) stillCount + 1 else 0
        if (grabbed == null && (stillCount > SETTLE_STEPS || stepCount > MAX_FREE_STEPS)) {
            isBusy = false
            positions.copyInto(previous)
        }
    }

    // region 거리 제약

    private fun makeLinks() {
        for (node in 0 until NODE_COUNT) {
            val column = node % COLUMNS
            val row = node / COLUMNS
            if (column > 0) join(node, node - 1, 0.91f)
            if (row > 0) join(node, node - COLUMNS, 0.97f)
            if (row > 0 && column > 0) {
                join(node, node - COLUMNS - 1, 0.46f)
                join(node - COLUMNS, node - 1, 0.46f)
            }
            if (column > 1) join(node, node - 2, 0.16f)
            if (row > 1) join(node, node - 2 * COLUMNS, 0.28f)
            if (row > 2) join(node, node - 3 * COLUMNS, 0.055f)
        }
    }

    private fun join(
        a: Int,
        b: Int,
        stiffness: Float,
    ) {
        linkNodes[linkCount * 2] = a
        linkNodes[linkCount * 2 + 1] = b
        linkLengths[linkCount] = distance(a, b)
        linkStiffness[linkCount] = stiffness
        linkCount += 1
    }

    private fun distance(
        a: Int,
        b: Int,
    ): Float {
        val x = positions[a * 3] - positions[b * 3]
        val y = positions[a * 3 + 1] - positions[b * 3 + 1]
        val z = positions[a * 3 + 2] - positions[b * 3 + 2]
        return sqrt(x * x + y * y + z * z)
    }

    private fun solveLinks(reversed: Boolean) {
        val p = positions
        for (order in 0 until linkCount) {
            val link = if (reversed) linkCount - 1 - order else order
            val nodeA = linkNodes[link * 2]
            val nodeB = linkNodes[link * 2 + 1]
            val weightA = if (isPinned[nodeA]) 0f else 1f
            val weightB = if (isPinned[nodeB]) 0f else 1f
            val total = weightA + weightB
            if (total == 0f) continue
            val a = nodeA * 3
            val b = nodeB * 3
            val x = p[a] - p[b]
            val y = p[a + 1] - p[b + 1]
            val z = p[a + 2] - p[b + 2]
            val length = sqrt(x * x + y * y + z * z + 1e-8f)
            val correction = linkStiffness[link] * (1 - linkLengths[link] / length) / total
            p[a] -= weightA * x * correction
            p[a + 1] -= weightA * y * correction
            p[a + 2] -= weightA * z * correction
            p[b] += weightB * x * correction
            p[b + 1] += weightB * y * correction
            p[b + 2] += weightB * z * correction
        }
    }

    // endregion

    // region 충돌

    private fun resolveCollisions() {
        pushOutOfBody()
        separateNeighborRows()
        for (column in 0 until COLUMNS) stackColumn(column)
        for (node in 0 until NODE_COUNT) {
            if (isPinned[node]) continue
            positions[node * 3] = radius[node] * directionX[node % COLUMNS]
            positions[node * 3 + 1] = radius[node] * directionY[node % COLUMNS]
        }
    }

    private fun pushOutOfBody() {
        for (node in 0 until NODE_COUNT) {
            val i = node * 3
            val dirX = directionX[node % COLUMNS]
            val dirY = directionY[node % COLUMNS]
            var r = positions[i] * dirX + positions[i + 1] * dirY
            val z = max(FLOOR_HEIGHT, positions[i + 2])
            contactDamping[node] = if (z <= FLOOR_HEIGHT + 0.1f) FLOOR_DAMPING else FREE_DAMPING

            val upper = 171 * ellipse((z - 332) / 147)
            val belly = 166 * ellipse((z - 107) / 138)
            var limit = max(max(upper, belly), 129f) / sqrt(dirX * dirX + dirY * dirY * 1.26f)

            val side = if (dirX < 0) -1 else 1
            // 팔은 천을 바깥으로 밀어낸다.
            val armX = 144f * side
            val armHalf = sectionHalf(armX, ARM_Y, 149f, 56f, dirX, dirY, z)
            if (armHalf > 0) limit = max(limit, armX * dirX + ARM_Y * dirY + armHalf)
            // 다리는 천이 앞을 덮지 않도록 안쪽에 둔다.
            val legX = 151f * side
            val legHalf = sectionHalf(legX, LEG_Y, 52f, if (isCat) 56f else 62f, dirX, dirY, z)
            val legNear = legX * dirX + LEG_Y * dirY
            if (legHalf > 0 && legNear > 0) r = min(r, max(limit, legNear - legHalf))

            if (r < limit) {
                r = limit
                contactDamping[node] = BODY_DAMPING
            }
            if (!isPinned[node]) {
                positions[i] = r * dirX
                positions[i + 1] = r * dirY
                positions[i + 2] = z
            }
            radius[node] = positions[i] * dirX + positions[i + 1] * dirY
            minRadius[node] = limit
        }
    }

    /** 팔다리 구(球)를 각도 단면으로 잘랐을 때의 반폭. 닿지 않으면 0. */
    private fun sectionHalf(
        x: Float,
        y: Float,
        z: Float,
        size: Float,
        dirX: Float,
        dirY: Float,
        height: Float,
    ): Float {
        val across = x * dirY - y * dirX
        val dz = height - z
        return sqrt(max(0f, size * size - across * across - dz * dz))
    }

    /** 위아래로 이웃한 줄이 서로 뚫고 지나가지 않게 벌린다. */
    private fun separateNeighborRows() {
        for (pass in 0 until 2) {
            for (order in COLUMNS until NODE_COUNT) {
                val node = if (pass == 1) NODE_COUNT - 1 + COLUMNS - order else order
                val above = node - COLUMNS
                val weight = if (isPinned[node]) 0f else 1f
                val weightAbove = if (isPinned[above]) 0f else 1f
                if (weight + weightAbove == 0f) continue

                val zNode = node * 3 + 2
                val zAbove = above * 3 + 2
                val gap = radius[node] - radius[above] + SLOPE * (positions[zAbove] - positions[zNode])
                val need = 6.15f - gap
                if (need <= 0) continue

                val share = need * weight / (weight + weightAbove)
                val shareAbove = need - share
                val sink = min(max(0f, positions[zNode] - FLOOR_HEIGHT), share * 0.495f)
                positions[zNode] -= sink
                radius[node] += share - sink * SLOPE
                val shrink = min(max(0f, radius[above] - minRadius[above]), shareAbove * 0.44f)
                radius[above] -= shrink
                positions[zAbove] += (shareAbove - shrink) / SLOPE
            }
        }
    }

    /** 한 열 전체를 단조 회귀로 정렬해 여러 겹 쌓인 접촉을 한 번에 푼다. */
    private fun stackColumn(column: Int) {
        var last = -1
        for (row in 2 until ROWS) {
            val node = row * COLUMNS + column
            last += 1
            levels[last] = radius[node] - SLOPE * positions[3 * node + 2] - ROW_GAP * row
            levelSizes[last] = 1
            while (last > 0 && levels[last - 1] > levels[last]) {
                val size = levelSizes[last - 1] + levelSizes[last]
                levels[last - 1] =
                    (levels[last - 1] * levelSizes[last - 1] + levels[last] * levelSizes[last]) / size
                last -= 1
                levelSizes[last] = size
            }
        }

        val collar = COLUMNS + column
        val minimum = radius[collar] - SLOPE * positions[3 * collar + 2] - ROW_GAP
        var row = 2
        for (block in 0..last) {
            val level = max(minimum, levels[block])
            repeat(levelSizes[block]) {
                val node = row * COLUMNS + column
                val z = 3 * node + 2
                val delta = level + row * ROW_GAP + SLOPE * positions[z] - radius[node]
                val push =
                    max(
                        max(minRadius[node] - radius[node], delta * 0.43f),
                        delta - SLOPE * (positions[z] - FLOOR_HEIGHT),
                    )
                radius[node] += push
                positions[z] += (push - delta) / SLOPE
                row += 1
            }
        }
    }

    // endregion

    companion object {
        const val COLUMNS = 81
        const val ROWS = 32
        const val NODE_COUNT = COLUMNS * ROWS

        private const val MAX_LINKS = NODE_COUNT * 7
        private const val SLOPE = 1.15f
        private const val ROW_GAP = 6.4f
        private const val FLOOR_HEIGHT = 8f
        private const val ARM_Y = -104f
        private const val LEG_Y = -180f
        private const val FREE_DAMPING = 0.961f
        private const val BODY_DAMPING = 0.85f
        private const val FLOOR_DAMPING = 0.46f
        private const val SOLVER_PASSES = 7
        private const val SETTLE_STEPS = 9
        private const val MAX_FREE_STEPS = 122

        private fun ellipse(t: Float): Float = sqrt(max(0f, 1 - t * t))
    }
}
