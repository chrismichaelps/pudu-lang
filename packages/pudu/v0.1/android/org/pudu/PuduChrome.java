package org.pudu;

import android.app.Dialog;
import android.content.res.ColorStateList;
import android.graphics.Color;
import android.graphics.drawable.Drawable;
import android.view.Window;
import android.widget.Button;
import android.widget.Toolbar;

/** The colors of the views the host adds around the program's nodes: the
 *  toolbar's title and up arrow, the tab labels and a sheet's ground. The node
 *  painter never reaches them, so they take the Surface and Ink roles here. */
final class PuduChrome {
  /** The luminance above which a ground needs dark text. */
  private static final float LIGHT_GROUND = 0.5f;

  private static int surface, ink;

  private PuduChrome() {}

  /** Records the colors of the appearance in effect, for the calls below. */
  static void colors(int ground, int text) {
    surface = ground;
    ink = text;
  }

  static boolean lightGround() { return Color.luminance(surface) > LIGHT_GROUND; }

  /** The arrow is mutated first: the theme shares its drawable between views. */
  static void bar(Toolbar bar) {
    bar.setTitleTextColor(ink);
    Drawable up = bar.getNavigationIcon();
    if (up != null) up.mutate().setTint(ink);
  }

  static void label(Button label) { label.setTextColor(ink); }

  /** Tints the window's background, which keeps the platform's shape and inset. */
  static void sheet(Dialog sheet) {
    Window window = sheet.getWindow();
    if (window != null) window.getDecorView().setBackgroundTintList(ColorStateList.valueOf(surface));
  }
}
