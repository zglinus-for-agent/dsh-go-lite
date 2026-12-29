package io.github.ccch1mneyyy.dsh_app.pet

/** A rectangle in physical pixels, relative to the rest frame's top-left. */
data class FramePx(val left: Int, val top: Int, val right: Int, val bottom: Int) {
    val width: Int get() = right - left
    val height: Int get() = bottom - top

    fun union(o: FramePx) = FramePx(minOf(left, o.left), minOf(top, o.top), maxOf(right, o.right), maxOf(bottom, o.bottom))

    fun contains(o: FramePx) = o.left >= left && o.top >= top && o.right <= right && o.bottom <= bottom

    fun contains(x: Float, y: Float) = x >= left && x < right && y >= top && y < bottom

    /** On screen, with the rest frame's top-left at [rest]. */
    fun at(rest: WindowPos) = ScreenRect(rest.x + left, rest.y + top, rest.x + right, rest.y + bottom)

    companion object {
        fun windowAt(rest: WindowPos, frame: FramePx) = WindowPos(rest.x + frame.left, rest.y + frame.top)
        fun restOf(window: WindowPos, frame: FramePx) = WindowPos(window.x - frame.left, window.y - frame.top)
    }
}
/** Static frame helpers used by phone-control overlays (the pet feature itself is removed). */
object PetFrames {
    fun windowAt(rest: WindowPos, frame: FramePx) = WindowPos(rest.x + frame.left, rest.y + frame.top)
    fun restOf(window: WindowPos, frame: FramePx) = WindowPos(window.x - frame.left, window.y - frame.top)
}
