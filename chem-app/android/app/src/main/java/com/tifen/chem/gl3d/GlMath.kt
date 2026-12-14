package com.tifen.chem.gl3d

import android.opengl.Matrix
import com.tifen.chem.Vec3
import kotlin.math.cos
import kotlin.math.sin

/** 4×4 矩阵小工具（列主序，与 android.opengl.Matrix 一致） */
object Mat {
    fun identity(): FloatArray = FloatArray(16).also { Matrix.setIdentityM(it, 0) }

    fun compose(
        tx: Float = 0f, ty: Float = 0f, tz: Float = 0f,
        rotXDeg: Float = 0f, rotYDeg: Float = 0f, rotZDeg: Float = 0f,
        sx: Float = 1f, sy: Float = sx, sz: Float = sx
    ): FloatArray {
        val m = identity()
        Matrix.translateM(m, 0, tx, ty, tz)
        if (rotYDeg != 0f) Matrix.rotateM(m, 0, rotYDeg, 0f, 1f, 0f)
        if (rotXDeg != 0f) Matrix.rotateM(m, 0, rotXDeg, 1f, 0f, 0f)
        if (rotZDeg != 0f) Matrix.rotateM(m, 0, rotZDeg, 0f, 0f, 1f)
        if (sx != 1f || sy != 1f || sz != 1f) Matrix.scaleM(m, 0, sx, sy, sz)
        return m
    }

    fun multiply(a: FloatArray, b: FloatArray): FloatArray {
        val out = FloatArray(16)
        Matrix.multiplyMM(out, 0, a, 0, b, 0)
        return out
    }

    fun transformPoint(m: FloatArray, p: Vec3): Vec3 {
        val v = floatArrayOf(p.x, p.y, p.z, 1f)
        val out = FloatArray(4)
        Matrix.multiplyMV(out, 0, m, 0, v, 0)
        val w = if (out[3] == 0f) 1f else out[3]
        return Vec3(out[0] / w, out[1] / w, out[2] / w)
    }

    /** 法线矩阵（模型矩阵左上 3×3 的逆转置），写入 9 元数组 */
    fun normalMatrix(model: FloatArray): FloatArray {
        val inv = FloatArray(16)
        if (!Matrix.invertM(inv, 0, model, 0)) {
            return floatArrayOf(model[0], model[1], model[2], model[4], model[5], model[6], model[8], model[9], model[10])
        }
        return floatArrayOf(
            inv[0], inv[4], inv[8],
            inv[1], inv[5], inv[9],
            inv[2], inv[6], inv[10]
        )
    }
}

/** 相机：轨道式（yaw/pitch/距离）+ 平移目标点 */
class GlCamera(
    var yaw: Float = 0.55f,
    var pitch: Float = 0.42f,
    var distance: Float = 10f,
    var target: Vec3 = Vec3(0f, 0.2f, 0f),
    var fovDeg: Float = 42f
) {
    fun eye(): Vec3 {
        val cp = cos(pitch); val sp = sin(pitch)
        return Vec3(
            target.x + distance * cp * sin(yaw),
            target.y + distance * sp,
            target.z + distance * cp * cos(yaw)
        )
    }

    fun viewMatrix(): FloatArray {
        val e = eye()
        val m = FloatArray(16)
        Matrix.setLookAtM(m, 0, e.x, e.y, e.z, target.x, target.y, target.z, 0f, 1f, 0f)
        return m
    }

    fun projMatrix(aspect: Float): FloatArray {
        val m = FloatArray(16)
        Matrix.perspectiveM(m, 0, fovDeg, aspect, 0.08f, 80f)
        return m
    }

    /** 相机右/上方向（世界空间），用于平移手势与广告牌 */
    fun right(): Vec3 = Vec3(cos(yaw), 0f, -sin(yaw))
    fun up(): Vec3 {
        val f = forward()
        return right().cross(f).normalized()
    }
    fun forward(): Vec3 = (target - eye()).normalized()
}

/** 颜色工具：0xRRGGBB -> 线性 RGB（着色器内按线性光照计算） */
fun hexToLinear(hex: Int): FloatArray {
    fun ch(v: Int): Float {
        val s = v / 255f
        return if (s <= 0.04045f) s / 12.92f else Math.pow(((s + 0.055f) / 1.055f).toDouble(), 2.4).toFloat()
    }
    return floatArrayOf(ch((hex shr 16) and 0xFF), ch((hex shr 8) and 0xFF), ch(hex and 0xFF))
}
