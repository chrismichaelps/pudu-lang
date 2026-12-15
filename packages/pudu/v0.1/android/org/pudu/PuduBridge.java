package org.pudu;

import android.app.Activity;
import android.app.AlertDialog;
import android.app.UiModeManager;
import android.graphics.Canvas;
import android.graphics.Paint;
import android.graphics.RectF;
import android.content.Context;
import android.view.inputmethod.InputMethodManager;
import android.graphics.Typeface;
import android.graphics.drawable.ColorDrawable;
import android.graphics.drawable.GradientDrawable;
import android.animation.LayoutTransition;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;
import android.view.Choreographer;
import android.view.Gravity;
import android.view.HapticFeedbackConstants;
import android.view.View;
import android.view.ViewGroup;
import android.widget.CompoundButton;
import android.widget.FrameLayout;
import android.widget.GridView;
import android.widget.LinearLayout;
import android.widget.NumberPicker;
import android.widget.ProgressBar;
import android.widget.RadioButton;
import android.widget.RadioGroup;
import android.widget.ScrollView;
import android.widget.SeekBar;
import android.widget.TextView;
import java.nio.charset.StandardCharsets;
import java.util.ArrayDeque;

/** What the C host reaches through Java: views the framework only builds in
 *  Java, quiet value updates, dialogs and the main thread. Every decision is
 *  the host's; these methods only realize them. */
public final class PuduBridge {
  private PuduBridge() {}

  static Activity activity;
  static FrameLayout surface;
  static final Handler main = new Handler(Looper.getMainLooper());
  /** Set while the host writes a value, so the listener it fires stays silent. */
  static boolean quiet;
  static boolean testing;
  static boolean firstShown;
  static int taps;
  static String typed;
  static boolean controls, capabilities;
  static boolean frameActive;
  static long lastFrameNanos;
  static final Choreographer.FrameCallback frameCallback = new Choreographer.FrameCallback() {
    @Override
    public void doFrame(long frameTimeNanos) {
      if (!frameActive) return;
      long dtRaw = lastFrameNanos > 0L ? (frameTimeNanos - lastFrameNanos) / 1000L : 16667L;
      lastFrameNanos = frameTimeNanos;
      int dtMicros = dtRaw < 1L ? 1 : (dtRaw > 1000000L ? 1000000 : (int) dtRaw);
      long tsMs = frameTimeNanos / 1000000L;
      int high = (int) (tsMs >> 32);
      int low = (int) (tsMs & 0xffffffffL);
      event(60, 0, "", dtMicros, new int[] { high, low });
      Choreographer.getInstance().postFrameCallback(this);
    }
  };

  /** Starts or stops hardware Choreographer frame ticks on the main thread. */
  static void frame(boolean active, int preferredHz) {
    if (!active) {
      frameActive = false;
      lastFrameNanos = 0L;
      Choreographer.getInstance().removeFrameCallback(frameCallback);
      return;
    }
    if (!frameActive) {
      frameActive = true;
      lastFrameNanos = 0L;
      Choreographer.getInstance().postFrameCallback(frameCallback);
    }
  }

  static native void start(Activity activity, ViewGroup root, float density, boolean night, boolean testing);
  static native void event(int kind, int tag, String text, int detail, int[] words);
  static native void applyCommit(long commit);
  static native void configured(boolean night);
  static native View rowView(int list, int position);
  static native void selfTest(int taps, String typed, boolean controls);
  static native void report();
  static native void perform(long task);

  /** Runs a Java call the program asked for on the main thread; the program waits. */
  static void runOnMain(long task) { main.post(() -> perform(task)); }

  /* Text crosses the boundary as UTF-8 bytes in both directions. */
  static String decode(byte[] bytes) { return new String(bytes, StandardCharsets.UTF_8); }
  static byte[] encode(String text) { return text.getBytes(StandardCharsets.UTF_8); }

  /** Applies a commit on the main thread; the first one shown starts a self-test. */
  static void post(long commit) {
    main.post(() -> {
      applyCommit(commit);
      if (testing && !firstShown) {
        firstShown = true;
        main.postDelayed(() -> {
          if (capabilities) PuduTests.capabilities();
          else selfTest(taps, typed, controls);
        }, 500);
      }
    });
  }

  /** The program ended: reports what the screen shows under a self-test, then closes. */
  static void finish(int status, boolean report) {
    main.post(() -> {
      if (report) {
        report();
        PuduTests.reportAccess();
      }
      System.out.flush();
      activity.finishAndRemoveTask();
    });
  }

  static void tag(View view, int tag) { view.setTag(tag); }

  /** GPU RenderNode transform without triggering measure/layout. */
  static void transform(View view, float txDp, float tyDp, float sx, float sy, float rotDeg) {
    float density = view.getResources().getDisplayMetrics().density;
    view.setTranslationX(txDp * density);
    view.setTranslationY(tyDp * density);
    view.setScaleX(sx);
    view.setScaleY(sy);
    view.setRotation(rotDeg);
  }

  /** GPU RenderNode alpha without triggering measure/layout. */
  static void opacity(View view, float alpha) { view.setAlpha(alpha); }

  /** Native card/pill/surface styling: rounded background, stroke, padding, and Material elevation. */
  static void box(View view, int bgArgb, float radiusDp, float borderDp, int borderArgb, float padHDp, float padVDp, float elevationDp) {
    float density = view.getResources().getDisplayMetrics().density;
    GradientDrawable bg = new GradientDrawable();
    bg.setColor(bgArgb);
    if (radiusDp > 0.0f) bg.setCornerRadius(radiusDp * density);
    if (borderDp > 0.0f) bg.setStroke(Math.max(1, Math.round(borderDp * density)), borderArgb);
    view.setBackground(bg);
    if (padHDp > 0.0f || padVDp > 0.0f) {
      int ph = Math.round(padHDp * density);
      int pv = Math.round(padVDp * density);
      view.setPadding(ph, pv, ph, pv);
    }
    view.setElevation(elevationDp * density);
  }

  /** Native sizing, LinearLayout gap spacing/gravity, and visibility. */
  static void layout(View view, float widthDp, float heightDp, float spacingDp, int align, int dist, boolean hidden) {
    float density = view.getResources().getDisplayMetrics().density;
    view.setVisibility(hidden ? View.GONE : View.VISIBLE);
    ViewGroup.LayoutParams params = view.getLayoutParams();
    if (params == null) {
      params = new ViewGroup.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT);
    }
    if (widthDp > 0.0f) params.width = Math.round(widthDp * density);
    if (heightDp > 0.0f) params.height = Math.round(heightDp * density);
    view.setLayoutParams(params);
    if (view instanceof LinearLayout) {
      LinearLayout stack = (LinearLayout) view;
      int gap = Math.round(spacingDp * density);
      GradientDrawable divider = new GradientDrawable();
      divider.setSize(gap, gap);
      divider.setColor(0);
      stack.setDividerDrawable(divider);
      stack.setShowDividers(gap > 0 ? LinearLayout.SHOW_DIVIDER_MIDDLE : LinearLayout.SHOW_DIVIDER_NONE);
      if (align == 1) stack.setGravity(Gravity.START | Gravity.TOP);
      else if (align == 2) stack.setGravity(Gravity.CENTER);
      else if (align == 3) stack.setGravity(Gravity.END | Gravity.BOTTOM);
    }
  }

  static final class PuduCanvasView extends View {
    private int[] ops;
    private final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final RectF scratch = new RectF();
    PuduCanvasView(Activity ctx) { super(ctx); paint.setStrokeCap(Paint.Cap.ROUND); }
    void setOps(int[] next) { ops = next; invalidate(); }
    private static int argb(int rgba) { return (rgba & 0xFF00FF00) | ((rgba & 0xFF) << 16) | ((rgba >>> 16) & 0xFF); }
    @Override
    protected void onDraw(Canvas canvas) {
      if (ops == null) return;
      float d = getResources().getDisplayMetrics().density / 1000.0f;
      int i = 0;
      while (i < ops.length) {
        int op = ops[i++];
        if (op == 1 && i + 1 <= ops.length) {
          paint.setStyle(Paint.Style.FILL);
          paint.setColor(argb(ops[i++]));
          canvas.drawRect(0, 0, getWidth(), getHeight(), paint);
        } else if (op == 2 && i + 5 <= ops.length) {
          paint.setStyle(Paint.Style.FILL);
          paint.setColor(argb(ops[i]));
          float x = ops[i + 1] * d, y = ops[i + 2] * d;
          canvas.drawRect(x, y, x + ops[i + 3] * d, y + ops[i + 4] * d, paint);
          i += 5;
        } else if (op == 3 && i + 6 <= ops.length) {
          paint.setStyle(Paint.Style.FILL);
          paint.setColor(argb(ops[i]));
          float x = ops[i + 1] * d, y = ops[i + 2] * d, r = ops[i + 5] * d;
          scratch.set(x, y, x + ops[i + 3] * d, y + ops[i + 4] * d);
          canvas.drawRoundRect(scratch, r, r, paint);
          i += 6;
        } else if (op == 4 && i + 4 <= ops.length) {
          paint.setStyle(Paint.Style.FILL);
          paint.setColor(argb(ops[i]));
          canvas.drawCircle(ops[i + 1] * d, ops[i + 2] * d, ops[i + 3] * d, paint);
          i += 4;
        } else if (op == 5 && i + 6 <= ops.length) {
          paint.setStyle(Paint.Style.STROKE);
          paint.setColor(argb(ops[i]));
          paint.setStrokeWidth(ops[i + 5] * d);
          canvas.drawLine(ops[i + 1] * d, ops[i + 2] * d, ops[i + 3] * d, ops[i + 4] * d, paint);
          i += 6;
        } else if (op == 6 && i + 7 <= ops.length) {
          paint.setStyle(Paint.Style.STROKE);
          paint.setColor(argb(ops[i]));
          paint.setStrokeWidth(ops[i + 6] * d);
          float cx = ops[i + 1] * d, cy = ops[i + 2] * d, rad = ops[i + 3] * d;
          scratch.set(cx - rad, cy - rad, cx + rad, cy + rad);
          canvas.drawArc(scratch, ops[i + 4] / 1000.0f, ops[i + 5] / 1000.0f, false, paint);
          i += 7;
        } else {
          break;
        }
      }
    }
  }

  static View canvas() { return new PuduCanvasView(activity); }

  static void draw(View view, int[] ops) {
    if (view instanceof PuduCanvasView) ((PuduCanvasView) view).setOps(ops);
  }

  static void focus(View view, boolean on) {
    InputMethodManager imm = (InputMethodManager) activity.getSystemService(Context.INPUT_METHOD_SERVICE);
    if (on) {
      view.requestFocus();
      if (imm != null) imm.showSoftInput(view, InputMethodManager.SHOW_IMPLICIT);
    } else {
      view.clearFocus();
      if (imm != null) imm.hideSoftInputFromWindow(view.getWindowToken(), 0);
    }
  }

  static void scrollTo(View view, boolean isList, int target, boolean animated) {
    if (isList && view instanceof GridView) {
      GridView grid = (GridView) view;
      int idx = Math.max(0, target);
      if (animated) grid.smoothScrollToPositionFromTop(idx, 0);
      else grid.setSelection(idx);
    } else if (view instanceof ScrollView) {
      ScrollView scroll = (ScrollView) view;
      float density = view.getResources().getDisplayMetrics().density;
      int y = Math.round((target / 1000.0f) * density);
      if (animated) scroll.smoothScrollTo(0, y);
      else scroll.scrollTo(0, y);
    }
  }

  /** Padding the content scrolls through, so a target lands below the header. */
  static void scrollCover(View view, float height) {
    int top = Math.round(height * view.getResources().getDisplayMetrics().density);
    ((ViewGroup) view).setClipToPadding(false);
    view.setPadding(view.getPaddingLeft(), top, view.getPaddingRight(), view.getPaddingBottom());
  }

  static View activeToast;

  /** Floating rounded pill overlay auto-dismissing after durationMs. */
  static void toast(int tone, int durationMs, String message) {
    if (surface == null) return;
    if (activeToast != null) {
      surface.removeView(activeToast);
      activeToast = null;
    }
    int ms = durationMs == 0 ? 2500 : Math.max(200, Math.min(10000, durationMs));
    float density = activity.getResources().getDisplayMetrics().density;
    TextView pill = new TextView(activity);
    pill.setText(message);
    pill.setTextColor(0xFFFFFFFF);
    int ph = Math.round(16 * density), pv = Math.round(10 * density);
    pill.setPadding(ph, pv, ph, pv);
    GradientDrawable bg = new GradientDrawable();
    int bgColor = tone == 1 ? 0xE62E7D32 : tone == 2 ? 0xE6EF6C00 : tone == 3 ? 0xE6C62828 : 0xE6222222;
    bg.setColor(bgColor);
    bg.setCornerRadius(18 * density);
    pill.setBackground(bg);
    pill.setElevation(6 * density);
    FrameLayout.LayoutParams lp = new FrameLayout.LayoutParams(
      ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT,
      Gravity.BOTTOM | Gravity.CENTER_HORIZONTAL);
    lp.bottomMargin = Math.round(24 * density);
    surface.addView(pill, lp);
    activeToast = pill;
    main.postDelayed(() -> {
      if (activeToast == pill) activeToast = null;
      surface.removeView(pill);
    }, ms);
  }

  static void dirs(int tag) { PuduEssentials.dirs(tag); }
  static void locale(int tag) { PuduEssentials.locale(tag); }
  static void font(View view, float sizeSp, String pathOrName) { PuduEssentials.font(view, sizeSp, pathOrName); }
  static void textFlow(View view, int lines, int cut, int strictness, int breaks) {
    PuduEssentials.textFlow((TextView) view, lines, cut, strictness, breaks);
  }
  static void pref(int tag, int op, String key, String val) { PuduEssentials.pref(tag, op, key, val); }
  static void inputMode(View view, int kb, int ret, boolean secure, int autocap, boolean correct, int limit) {
    PuduEssentials.inputMode(view, kb, ret, secure, autocap, correct, limit);
  }
  static void announce(String message) { PuduEssentials.announce(message); }
  static void a11yQuery(int tag) { PuduEssentials.a11yQuery(tag); }

  static int tagOf(View view) {
    Object tag = view.getTag();
    return tag instanceof Integer ? (Integer) tag : 0;
  }

  static void bold(TextView view, boolean bold) { view.setTypeface(null, bold ? Typeface.BOLD : Typeface.NORMAL); }

  /** A group whose children keep their measured sizes, separated by a gap. */
  static LinearLayout group(boolean vertical, int spacing) {
    LinearLayout group = new LinearLayout(activity);
    group.setOrientation(vertical ? LinearLayout.VERTICAL : LinearLayout.HORIZONTAL);
    group.setGravity(vertical ? Gravity.CENTER_HORIZONTAL : Gravity.CENTER_VERTICAL);
    GradientDrawable gap = new GradientDrawable();
    gap.setSize(spacing, spacing);
    gap.setColor(0);
    group.setDividerDrawable(gap);
    group.setShowDividers(LinearLayout.SHOW_DIVIDER_MIDDLE);
    return group;
  }

  static ScrollView scroll() {
    ScrollView scroll = new ScrollView(activity);
    scroll.setFillViewport(true);
    scroll.addView(group(true, 0), new ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));
    return scroll;
  }

  /** A material panel: a rounded translucent surface holding one column. */
  static LinearLayout material(int padding) {
    LinearLayout panel = group(true, padding);
    panel.setPadding(padding, padding, padding, padding);
    return panel;
  }

  /** Materials 1 to 3 from thin to thick: the surface color at rising opacity. */
  static boolean materialStyle(View view, int code, int surfaceColor) {
    if (code < 1 || code > 3) return false;
    int[] opacity = {0, 0x99, 0xCC, 0xEE};
    GradientDrawable panel = new GradientDrawable();
    panel.setCornerRadius(16 * activity.getResources().getDisplayMetrics().density);
    panel.setColor((opacity[code] << 24) | (surfaceColor & 0x00FFFFFF));
    view.setBackground(panel);
    return true;
  }

  static ProgressBar progress(boolean indeterminate) {
    ProgressBar bar = indeterminate ? new ProgressBar(activity)
        : new ProgressBar(activity, null, android.R.attr.progressBarStyleHorizontal);
    if (!indeterminate) {
      bar.setMax(1000);
      bar.setMinimumWidth((int) (200 * activity.getResources().getDisplayMetrics().density));
    }
    return bar;
  }

  /** The column a scroll view or material places children in. */
  static LinearLayout inner(ViewGroup view) {
    return view instanceof ScrollView ? (LinearLayout) ((ScrollView) view).getChildAt(0) : (LinearLayout) view;
  }

  static void quietText(TextView view, String text) {
    if (view.getText().toString().equals(text)) return;
    quiet = true;
    view.setText(text);
    quiet = false;
  }

  static void quietChecked(CompoundButton view, boolean on) {
    quiet = true;
    view.setChecked(on);
    quiet = false;
  }

  static void listen(View view, int kind) { PuduListener.attach(view, kind); }

  static void stepped(View view, int low, int step) { PuduListener.of(view).steps(low, step); }

  /** A stepper's range as step indexes, each labelled with its value. */
  static void steps(NumberPicker picker, int low, int high, int step) {
    int count = (int) (((long) high - low) / step);
    String[] labels = new String[count + 1];
    for (int i = 0; i <= count; i++) labels[i] = Long.toString((long) low + (long) i * step);
    picker.setDisplayedValues(null);
    picker.setMinValue(0);
    picker.setMaxValue(count);
    picker.setDisplayedValues(labels);
    PuduListener.of(picker).steps(low, step);
  }

  static void slide(SeekBar bar, int value) {
    PuduListener listener = PuduListener.of(bar);
    int index = (int) Math.max(0, Math.min(bar.getMax(), ((long) value - listener.low) / listener.step));
    bar.setProgress(index);
  }

  static void step(NumberPicker picker, int value) {
    PuduListener listener = PuduListener.of(picker);
    picker.setValue((int) Math.max(picker.getMinValue(), Math.min(picker.getMaxValue(), ((long) value - listener.low) / listener.step)));
  }

  /** A segmented control's or wheel's labels replaced. */
  static void options(View view, String[] labels) {
    if (view instanceof RadioGroup) {
      RadioGroup group = (RadioGroup) view;
      quiet = true;
      group.removeAllViews();
      for (int i = 0; i < labels.length; i++) {
        RadioButton button = new RadioButton(activity);
        button.setId(i + 1);
        button.setText(labels[i]);
        group.addView(button);
      }
      quiet = false;
    } else {
      NumberPicker wheel = (NumberPicker) view;
      wheel.setDisplayedValues(null);
      wheel.setMinValue(0);
      wheel.setMaxValue(labels.length - 1);
      wheel.setDisplayedValues(labels);
    }
  }

  static int optionCount(View view) {
    return view instanceof RadioGroup ? ((RadioGroup) view).getChildCount() : ((NumberPicker) view).getMaxValue() + 1;
  }

  static void select(View view, int index) {
    if (view instanceof RadioGroup) {
      quiet = true;
      ((RadioGroup) view).check(index + 1);
      quiet = false;
    } else {
      ((NumberPicker) view).setValue(index);
    }
  }

  /* The controls self-test drives, as on iOS. */
  static void driveSlider(SeekBar bar) { PuduListener.of(bar).slid(bar, 3, true); bar.setProgress(3); }
  static void driveStepper(NumberPicker picker) {
    int next = Math.min(picker.getMaxValue(), picker.getValue() + 1);
    picker.setValue(next);
    PuduListener.of(picker).onValueChange(picker, next - 1, next);
  }
  static void driveChoice(View view) {
    if (view instanceof RadioGroup) ((RadioGroup) view).check(2);
    else {
      ((NumberPicker) view).setValue(2);
      PuduListener.of(view).onValueChange((NumberPicker) view, 0, 2);
    }
  }

  static GridView list(int node) { return PuduList.make(node); }

  static void listShape(GridView list, int total, int first, int rows, int columns) {
    PuduList.shape(list, total, first, rows, columns);
  }

  /** From API 35 the system draws content behind the status bar, which then
   *  shows the surface itself; earlier systems take its color directly. */
  @SuppressWarnings("deprecation")
  static void surface(int color, int accent, int ink) {
    surface.setBackgroundColor(color);
    if (Build.VERSION.SDK_INT < 35) activity.getWindow().setStatusBarColor(color);
    PuduList.accent = accent;
    PuduChrome.colors(color, ink);
    PuduSystem.restyle();
    PuduNavigator.repaint();
    PuduTabs.repaint();
  }

  static void appearance(int code) {
    if (Build.VERSION.SDK_INT >= 31) {
      int[] modes = {UiModeManager.MODE_NIGHT_AUTO, UiModeManager.MODE_NIGHT_NO, UiModeManager.MODE_NIGHT_YES};
      ((UiModeManager) activity.getSystemService(Activity.UI_MODE_SERVICE)).setApplicationNightMode(modes[code]);
    }
  }

  static void detach(View view) {
    if (view.getParent() instanceof ViewGroup) ((ViewGroup) view.getParent()).removeView(view);
  }

  /** Places a child at an index of a group, or last for -1; a child already
   *  in the group moves. Answers false for an index past the group's end. */
  static boolean place(ViewGroup group, View child, int index) {
    int count = group.getChildCount();
    if (index > count) return false;
    if (child.getParent() == group) {
      group.removeView(child);
      count -= 1;
    } else {
      detach(child);
    }
    group.addView(child, index < 0 || index > count ? count : index);
    return true;
  }

  static boolean animated(ViewGroup group) { return group.getLayoutTransition() != null; }

  /** Animated groups animate placements with the platform transition; the
   *  system's animator scale, zero under reduced motion, governs it. */
  static void animate(ViewGroup group, boolean on) { group.setLayoutTransition(on ? new LayoutTransition() : null); }

  /** Shows a node as the screen's content: filling the screen, or centered. */
  static void root(View view, boolean fill) {
    surface.removeAllViews();
    if (view == null) {
      PuduTabs.close();
      PuduNavigator.close();
      return;
    }
    detach(view);
    FrameLayout.LayoutParams placed = fill
        ? new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT)
        : new FrameLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT, Gravity.CENTER);
    surface.addView(view, placed);
  }

  /* Navigation, pull to refresh, requests and wake; the host has checked each instruction. */
  static void navigate(int[] ids, View[] bodies, boolean[] fills, String[] titles, int sheetStyle, int sheet, View sheetBody,
      boolean sheetFills) {
    PuduTabs.close();
    PuduNavigator.show(ids, bodies, fills, titles, sheetStyle, sheet, sheetBody, sheetFills);
  }

  /** The body on top of a navigation, or null when none is shown. */
  static View navigationTop() { return PuduTabs.shown() ? PuduTabs.top() : PuduNavigator.top(); }

  static void refresh(ViewGroup view, int tag, boolean on) { PuduRefresh.set(view, tag, on); }
  static void settleRefresh(int[] queued) { PuduRefresh.settle(queued); }
  static int fetch(int generation, String method, String url, String[] headers, String body) {
    return PuduFetch.start(generation, method, url, headers, body);
  }
  static void cancelFetch(int generation) { PuduFetch.cancel(generation); }
  static void wake(long delay) { PuduFetch.wake(delay); }
  static android.widget.ImageView image() { return PuduImage.make(); }
  static void open(int tag, String url) { PuduSystem.open(tag, url); }
  static void follow(int tag, String url) { PuduSystem.follow(tag, url); }
  static void keep(String state) { PuduSystem.kept = state; }
  static void immersive(boolean on) { PuduSystem.immersive(on); }
  static void share(int tag, String text) { PuduSystem.share(tag, text); }
  static void copy(String text) { PuduSystem.copy(text); }
  static void paste(int tag) { PuduSystem.paste(tag); }
  static void status(int style, boolean hidden) { PuduSystem.status(style, hidden); }
  static void keychain(int tag, int op, String service, String account, String secret) {
    PuduSecure.keychain(tag, op, service, account, secret);
  }
  static void powerQuery(int tag) { PuduSecure.powerQuery(tag); }
  static void mediaPick(int tag, int kind) { PuduSecure.mediaPick(tag, kind); }
  static void netQuery(int tag) { PuduPlatform.netQuery(tag); }
  static void wsOpen(int tag, String url) { PuduPlatform.wsOpen(tag, url); }
  static void wsSend(int tag, String msg) { PuduPlatform.wsSend(tag, msg); }
  static void wsClose(int tag, int code) { PuduPlatform.wsClose(tag, code); }
  static void biometric(int tag, String reason) { PuduPlatform.biometric(tag, reason); }
  static void notifyLocal(int tag, int delaySeconds, String title, String body) {
    PuduPlatform.notifyLocal(tag, delaySeconds, title, body);
  }
  static void screenCfg(boolean keepAwake, int brightnessMilli) { PuduPlatform.screenCfg(keepAwake, brightnessMilli); }
  static void blur(View view, int style) { PuduPlatform.blur(view, style); }
  static void permQuery(int tag, int kind) { PuduPlatform.permQuery(tag, kind); }
  static void permissions(int[] kinds) { PuduPermission.check(kinds); }
  static void permission(int kind) { PuduPermission.request(kind); }
  static void settings() { PuduPermission.settings(); }
  static void storeRead(int tag, int place, String key) { PuduStore.read(tag, place, key); }
  static void storeWrite(int place, String key, String value) { PuduStore.write(place, key, value); }
  static void storeRemove(int place, String key) { PuduStore.remove(place, key); }
  static void device(int tag) { PuduDevice.describe(tag); }
  static void network(boolean watching) { PuduDevice.network(watching); }
  static void awake(boolean on) { PuduDevice.awake(on); }
  static void locate(int tag, int accuracy) { PuduLocation.locate(tag, accuracy); }
  static void track(boolean on, int accuracy, int distance) { PuduLocation.track(on, accuracy, distance); }
  static void notify(int id, long delay, String title, String body) { PuduNotify.schedule(id, delay, title, body); }
  static void unnotify(int id) { PuduNotify.cancel(id); }
  static void authenticate(int tag, String reason) { PuduAuth.authenticate(tag, reason); }
  static void browse(int tag, String url) { PuduMedia.browse(tag, url); }
  static void speak(int tag, int rate, String language, String text) { PuduMedia.speak(tag, rate, language, text); }
  static void hush() { PuduMedia.hush(); }
  static void battery(int tag) { PuduDevice.battery(tag); }
  static void brightness(int percent) { PuduDevice.brightness(percent); }
  static void orientation(int code) { PuduDevice.orientation(code); }
  static void sense(boolean on, int interval) { PuduDevice.sense(on, interval); }
  static void pickImage(int tag) { PuduMedia.pickImage(tag); }
  static android.webkit.WebView web() { return PuduWeb.makeWeb(); }
  static android.widget.VideoView video() { return PuduWeb.makeVideo(); }
  static void load(android.webkit.WebView view, String url) { PuduWeb.load(view, url); }
  static void media(android.widget.VideoView view, boolean playing, boolean looping, String source) { PuduWeb.media(view, playing, looping, source); }
  static void audio(int tag, boolean playing, boolean looping, String source) { PuduWeb.audio(tag, playing, looping, source); }
  static void keyboard() { PuduWeb.keyboard(); }
  static void back(boolean on) { PuduWeb.back(on); }
  static void pickContact(int tag) { PuduPick.contact(tag); }
  static void pickDocument(int tag, String types) { PuduPick.document(tag, types); }
  static void takePhoto(int tag) { PuduPick.photo(tag); }
  static void record(int tag, boolean on) { PuduPick.record(tag, on); }
  static void secure(boolean on) { PuduPick.secure(on); }
  static void toast(String text) { PuduPick.toast(text); }
  static void shareFile(int tag, String path) { PuduCompose.shareFile(tag, path); }
  static void addEvent(int tag, long start, long end, String title, String location) { PuduCompose.addEvent(tag, start, end, title, location); }
  static void composeMail(int tag, String to, String subject, String body) { PuduCompose.mail(tag, to, subject, body); }
  static void composeMessage(int tag, String to, String body) { PuduCompose.message(tag, to, body); }
  static void tabs(int[] ids, String[] names, int[] counts, int[] routes, View[] bodies, boolean[] fills, String[] titles, int selected,
      int sheetStyle, int sheet, View sheetBody, boolean sheetFills) {
    PuduTabs.show(ids, names, counts, routes, bodies, fills, titles, selected, sheetStyle, sheet, sheetBody, sheetFills);
  }
  static void source(android.widget.ImageView view, int origin, int scaling, String location) {
    PuduImage.source(view, origin, scaling, location);
  }

  static void gestures(View view, int tag, int mask) { PuduGestures.attach(view, tag, mask); }
  static void hitSlop(View view, int top, int right, int bottom, int left) { PuduGestures.hitSlop(view, top, right, bottom, left); }
  static void prefetchImage(String url) { PuduImage.prefetch(url); }
  static void imageTint(View view, int rgba) { PuduImage.tint(view, rgba); }
  static void vibrate(int durationMs) { PuduSystem.vibrate(durationMs); }
  static void printHtml(String jobName, String html) { PuduSystem.printHtml(jobName, html); }
  static void sensorWatch(int kind, int intervalMs) { PuduDevice.sensorWatch(kind, intervalMs); }
  static void scanCode(int tag, int formatsMask) { PuduScan.scan(tag, formatsMask); }
  static void registerPush(int tag) { PuduNotify.registerPush(tag); }
  static void gradient(View view, int sx, int sy, int ex, int ey, int startRgba, int endRgba) {
    PuduSurface.gradient(view, sx, sy, ex, ey, startRgba, endRgba);
  }
  static void scrollConfig(View view, int flags) { PuduSurface.scrollConfig(view, flags); }
  static void mapRegion(View view, int latMicro, int lonMicro, int latDeltaMicro, int lonDeltaMicro, int flags) {
    PuduSurface.mapRegion(view, latMicro, lonMicro, latDeltaMicro, lonDeltaMicro, flags);
  }
  static void mediaSeek(View view, int millis) { PuduWeb.mediaSeek(view, millis); }
  static void mediaVolume(View view, int permille) { PuduWeb.mediaVolume(view, permille); }
  static void appInfo(int tag) { PuduExtended.appInfo(tag); }
  static void screenCapture(int flags) { PuduExtended.screenCapture(flags); }
  static void cellular(int tag) { PuduExtended.cellular(tag); }
  static void systemUi(int rootBgRgba, int navBarRgba, int barStyle) { PuduExtended.systemUi(rootBgRgba, navBarRgba, barStyle); }
  static void splashHide(boolean hide, int fadeMs) { PuduExtended.splashHide(hide, fadeMs); }
  static void appleAuth(int tag, int scopesMask, String nonce) { PuduExtended.appleAuth(tag, scopesMask, nonce); }
  static void saveToLibrary(int tag, int kind, String path) { PuduExtended.saveToLibrary(tag, kind, path); }
  static void imageEdit(int tag, int w, int h, int rot, int flags, int quality, String path) {
    PuduTools.imageEdit(tag, w, h, rot, flags, quality, path);
  }
  static void videoThumb(int tag, int timeMs, int quality, String source) { PuduTools.videoThumb(tag, timeMs, quality, source); }
  static void watchHeading(boolean active) { PuduTools.watchHeading(active); }
  static void geocode(int tag, String address) { PuduTools.geocode(tag, address); }
  static void reverseGeocode(int tag, int latMicro, int lonMicro) { PuduTools.reverseGeocode(tag, latMicro, lonMicro); }
  static void bgTask(int tag, int minIntervalSec, int flags, String taskId) { PuduTools.bgTask(tag, minIntervalSec, flags, taskId); }
  static void launchIntent(int tag, int targetCode, String action, String uri) { PuduTools.launchIntent(tag, targetCode, action, uri); }
  static void clipQuery(int tag, boolean readImage) { PuduTools.clipQuery(tag, readImage); }
  static void clipSetImage(String path) { PuduTools.clipSetImage(path); }
  static void torch(boolean on, int levelPermille) { PuduHardware.torch(on, levelPermille); }
  static void quickActions(String payload) { PuduHardware.quickActions(payload); }
  static void speechListen(int tag, boolean active, String locale) { PuduHardware.speechListen(tag, active, locale); }
  static void geofence(int latMicro, int lonMicro, int radiusMeters, int flags, String regionId) {
    PuduHardware.geofence(latMicro, lonMicro, radiusMeters, flags, regionId);
  }
  static void bleScan(boolean active, String serviceUuid) { PuduHardware.bleScan(active, serviceUuid); }
  static void nfcScan(int tag, String prompt) { PuduHardware.nfcScan(tag, prompt); }
  static void iapQuery(int tag, String productIds) { PuduCommerce.iapQuery(tag, productIds); }
  static void iapPurchase(int tag, String productId) { PuduCommerce.iapPurchase(tag, productId); }
  static void iapRestore(int tag) { PuduCommerce.iapRestore(tag); }
  static void audioSession(int categoryCode, int flags) { PuduCommerce.audioSession(categoryCode, flags); }
  static void audioRecord(int tag, boolean active, int sampleRate) { PuduCommerce.audioRecord(tag, active, sampleRate); }
  static void diagQuery(int tag) { PuduCommerce.diagQuery(tag); }
  static void liveProgress(int id, int progress, int maxProgress, String title, String body) {
    PuduCommerce.liveProgress(id, progress, maxProgress, title, body);
  }

  static void traits(View view, int mask) { PuduAccess.of(view).traits(mask); }
  static void accessHint(View view, String hint) { PuduAccess.of(view).hint(hint); }
  static void accessValue(View view, String value) { PuduAccess.of(view).value(value); }
  static void actions(View view, int tag, String[] names) { PuduAccess.of(view).actions(tag, names); }

  static void menu(View view, int tag, int[] roles, String[] labels) { PuduMenus.attach(view, tag, roles, labels); }

  /* One alert shows at a time; later ones wait their turn. */
  static final ArrayDeque<AlertDialog> alerts = new ArrayDeque<>();
  static AlertDialog shown;

  static void alert(int tag, int style, String title, String message, int[] roles, String[] labels) {
    AlertDialog dialog = PuduMenus.alert(tag, style, title, message, roles, labels);
    dialog.setOnDismissListener(gone -> {
      shown = null;
      nextAlert();
    });
    alerts.add(dialog);
    nextAlert();
  }

  static void nextAlert() {
    if (shown != null || alerts.isEmpty()) return;
    shown = alerts.poll();
    shown.show();
  }

  /** Plays a haptic through the surface; codes follow Std.Mobile.Feedback. */
  static void haptic(int code) {
    int confirm = Build.VERSION.SDK_INT >= 30 ? HapticFeedbackConstants.CONFIRM : HapticFeedbackConstants.VIRTUAL_KEY;
    int reject = Build.VERSION.SDK_INT >= 30 ? HapticFeedbackConstants.REJECT : HapticFeedbackConstants.LONG_PRESS;
    int[] effects = {0, HapticFeedbackConstants.CLOCK_TICK, HapticFeedbackConstants.VIRTUAL_KEY,
        HapticFeedbackConstants.KEYBOARD_TAP, HapticFeedbackConstants.LONG_PRESS, confirm,
        HapticFeedbackConstants.LONG_PRESS, reject};
    surface.performHapticFeedback(effects[code]);
  }

  static void keepAwake(boolean enabled) { PuduWave6.keepAwake(activity, enabled); }
  static void contactsQuery(int tag, int limit, String query) { PuduWave6.contactsQuery(activity, tag, limit, query); }
  static void contactsAdd(int tag, String given, String family, String phone, String email) { PuduWave6.contactsAdd(activity, tag, given, family, phone, email); }
  static void contactsDelete(int tag, String contactId) { PuduWave6.contactsDelete(activity, tag, contactId); }
  static void calendarQuery(int tag, int startSec, int endSec) { PuduWave6.calendarQuery(activity, tag, startSec, endSec); }
  static void calendarDelete(int tag, String eventId) { PuduWave6.calendarDelete(activity, tag, eventId); }
  static void hapticPlay(int kind) { PuduWave6.hapticPlay(activity, kind); }
  static void localeQuery(int tag) { PuduWave6.localeQuery(activity, tag); }
  static void fontLoad(int tag, String family, String path) { PuduWave6.fontLoad(activity, tag, family, path); }
  static void netDetails(int tag) { PuduServices.netDetails(activity, tag); }
  static void downloadFile(int tag, String url, String dest) { PuduServices.downloadFile(tag, url, dest); }
  static void uploadFile(int tag, String url, String src, String method) { PuduServices.uploadFile(tag, url, src, method); }
  static void remindersQuery(int tag, boolean includeCompleted) { PuduServices.remindersQuery(activity, tag, includeCompleted); }
  static void remindersAdd(int tag, int dueSec, String title, String notes) { PuduServices.remindersAdd(activity, tag, dueSec, title, notes); }
  static void remindersComplete(int tag, boolean completed, String reminderId) { PuduServices.remindersComplete(activity, tag, completed, reminderId); }
  static void pluginCall(int tag, String plugin, String method, String payload) { PuduPlugin.call(activity, tag, plugin, method, payload); }
  static View customView() { return PuduPlugin.createHostContainer(activity); }
  static void customProp(View view, String typeName, String key, String value) { PuduPlugin.customProp(activity, view, typeName, key, value); }

  static ColorDrawable clear() { return new ColorDrawable(0); }
}
