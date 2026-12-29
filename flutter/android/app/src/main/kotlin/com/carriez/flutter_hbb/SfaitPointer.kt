package com.carriez.flutter_hbb

// SFAIT: "main de guidage". Pendant une session, la position de la souris du
// technicien est dessinee sur l'ecran du client (cercle + main), avec une onde
// quand il clique, pour montrer ou toucher. Aucun controle n'est effectue : la
// fenetre ne recoit aucun toucher et le client appuie lui-meme.
// Necessite l'autorisation "Afficher par-dessus les autres applis".

import android.animation.ValueAnimator
import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.PixelFormat
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.util.Log
import android.view.Gravity
import android.view.View
import android.view.WindowInsets
import android.view.WindowManager

object SfaitPointer {
    private const val TAG = "SfaitPointer"
    private const val HIDE_AFTER_MS = 10_000L
    private val main = Handler(Looper.getMainLooper())
    private var view: SfaitPointerView? = null
    private val hideRunnable = Runnable { removeView() }

    /** [x]/[y] en pixels reels de l'ecran. */
    fun onMouse(ctx: Context, mask: Int, x: Int, y: Int) {
        val isMove = mask == 0 || mask == LEFT_MOVE
        val isTap = mask == LEFT_DOWN
        if (!isMove && !isTap) return
        if (isMove && (x < 0 || y < 0)) return
        val app = ctx.applicationContext
        main.post {
            val v = ensureView(app) ?: return@post
            // Les clics arrivent sans coordonnees (0,0) : seul un mouvement deplace
            // la main, le clic s'affiche a la derniere position connue.
            if (isMove) v.moveTo(x.toFloat(), y.toFloat())
            if (isTap) v.tap()
            main.removeCallbacks(hideRunnable)
            main.postDelayed(hideRunnable, HIDE_AFTER_MS)
        }
    }

    fun hide() {
        main.post {
            main.removeCallbacks(hideRunnable)
            removeView()
        }
    }

    private fun canDraw(ctx: Context): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.M || Settings.canDrawOverlays(ctx)

    private fun ensureView(ctx: Context): SfaitPointerView? {
        view?.let { return it }
        if (!canDraw(ctx)) return null
        val wm = ctx.getSystemService(Context.WINDOW_SERVICE) as WindowManager
        val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        }
        val lp = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            type,
            WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE or
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS,
            PixelFormat.TRANSLUCENT
        )
        lp.gravity = Gravity.TOP or Gravity.START
        // Android 12+ : une fenetre superposee laisse passer les touchers du client
        // seulement si son opacite ne depasse pas 0.8.
        lp.alpha = 0.8f
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            lp.layoutInDisplayCutoutMode =
                WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
        }
        return try {
            val v = SfaitPointerView(ctx)
            wm.addView(v, lp)
            view = v
            v
        } catch (e: Exception) {
            Log.w(TAG, "addView failed", e)
            null
        }
    }

    private fun removeView() {
        val v = view ?: return
        view = null
        try {
            (v.context.getSystemService(Context.WINDOW_SERVICE) as WindowManager).removeView(v)
        } catch (e: Exception) {
            Log.w(TAG, "removeView failed", e)
        }
    }
}

class SfaitPointerView(ctx: Context) : View(ctx) {
    private val d = resources.displayMetrics.density
    private val blue = 0xFF2799FF.toInt()
    private val ringRadius = 16 * d
    private var px = -1f
    private var py = -1f
    private var tapProgress = -1f
    private var tapAnimator: ValueAnimator? = null
    private val loc = IntArray(2)

    private val ringOutline = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE; strokeWidth = 8 * d; color = Color.WHITE
    }
    private val ring = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE; strokeWidth = 4 * d; color = blue
    }
    private val dot = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = blue }
    private val hand = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        textSize = 46 * d; textAlign = Paint.Align.CENTER
    }
    private val wave = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE; strokeWidth = 5 * d; color = blue
    }

    fun moveTo(x: Float, y: Float) {
        px = x
        py = y
        invalidate()
    }

    fun tap() {
        tapAnimator?.cancel()
        tapAnimator = ValueAnimator.ofFloat(0f, 1f).apply {
            duration = 700
            addUpdateListener {
                tapProgress = it.animatedValue as Float
                invalidate()
            }
            start()
        }
    }

    override fun onDetachedFromWindow() {
        tapAnimator?.cancel()
        super.onDetachedFromWindow()
    }

    /** Hauteurs (px) cachees par la barre d'etat et la barre de navigation. */
    private fun systemBarInsets(): Pair<Int, Int> {
        val insets = rootWindowInsets
        var (top, bottom) = when {
            insets == null -> Pair(0, 0)
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.R -> {
                val bars = insets.getInsets(WindowInsets.Type.systemBars())
                Pair(bars.top, bars.bottom)
            }
            else -> {
                @Suppress("DEPRECATION")
                Pair(insets.systemWindowInsetTop, insets.systemWindowInsetBottom)
            }
        }
        // Repli si Android ne fournit pas les marges a cette fenetre : si elle descend
        // jusqu'en bas de l'ecran, la barre de navigation la recouvre.
        if (bottom == 0) {
            val real = android.graphics.Point()
            @Suppress("DEPRECATION")
            (context.getSystemService(Context.WINDOW_SERVICE) as WindowManager)
                .defaultDisplay.getRealSize(real)
            if (loc[1] + height >= real.y - 1) {
                val id = resources.getIdentifier("navigation_bar_height", "dimen", "android")
                if (id > 0) bottom = resources.getDimensionPixelSize(id)
            }
        }
        if (top == 0 && loc[1] <= 0) {
            val id = resources.getIdentifier("status_bar_height", "dimen", "android")
            if (id > 0) top = resources.getDimensionPixelSize(id)
        }
        return Pair(top, bottom)
    }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        if (px < 0 || py < 0) return
        getLocationOnScreen(loc)
        val x = px - loc[0]
        val y = py - loc[1]
        // Les barres systeme (etat, navigation) passent au-dessus de cette fenetre :
        // on ne peut pas dessiner dessus, seulement juste a cote.
        val (insetTop, insetBottom) = systemBarInsets()
        val visibleTop = insetTop.toFloat()
        val visibleBottom = (height - insetBottom).toFloat()
        val handSize = hand.textSize
        val hx = x.coerceIn(handSize / 2, width - handSize / 2)
        if (tapProgress in 0f..1f) {
            wave.alpha = ((1f - tapProgress) * 255).toInt()
            canvas.drawCircle(x, y, ringRadius + tapProgress * 46 * d, wave)
        }
        if (y > visibleBottom - ringRadius) {
            // Cible dans la barre de navigation : main qui pointe vers le bas, juste au-dessus.
            canvas.drawText("👇", hx, visibleBottom - handSize * 0.12f, hand)
            return
        }
        canvas.drawCircle(x, y, ringRadius, ringOutline)
        canvas.drawCircle(x, y, ringRadius, ring)
        canvas.drawCircle(x, y, 4 * d, dot)
        // La main pointe vers le haut, juste sous le cercle (et sous la barre d'etat).
        val handTop = maxOf(y + ringRadius, visibleTop)
        canvas.drawText("👆", hx, handTop + handSize * 0.95f, hand)
    }
}
