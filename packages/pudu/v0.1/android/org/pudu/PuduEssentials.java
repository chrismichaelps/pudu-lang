package org.pudu;

import android.content.Context;
import android.content.SharedPreferences;
import android.graphics.Typeface;
import android.os.Build;
import android.provider.Settings;
import android.text.InputFilter;
import android.text.InputType;
import android.text.TextUtils;
import android.text.format.DateFormat;
import android.text.method.PasswordTransformationMethod;
import android.view.View;
import android.view.accessibility.AccessibilityManager;
import android.view.inputmethod.EditorInfo;
import android.widget.EditText;
import android.widget.TextView;
import java.io.File;
import java.util.ArrayList;
import java.util.Currency;
import java.util.Locale;
import java.util.TimeZone;

/** Platform essentials for the Android host: sandboxed directories, locale,
 *  runtime custom fonts, fast SharedPreferences, keyboard input modes, and
 *  TalkBack accessibility announcements/queries. */
final class PuduEssentials {
  private PuduEssentials() {}

  static void dirs(int tag) {
    String docs = PuduBridge.activity.getFilesDir().getAbsolutePath();
    String caches = PuduBridge.activity.getCacheDir().getAbsolutePath();
    String tmp = System.getProperty("java.io.tmpdir", caches);
    PuduBridge.event(61, tag, docs + "\t" + caches + "\t" + tmp, 0, null);
  }

  static void locale(int tag) {
    Locale loc = Locale.getDefault();
    String lang = loc.toLanguageTag();
    String region = loc.getCountry();
    String currency = "";
    try {
      Currency cur = Currency.getInstance(loc);
      if (cur != null) currency = cur.getCurrencyCode();
    } catch (IllegalArgumentException ignored) {}
    String tz = TimeZone.getDefault().getID();
    int is24 = DateFormat.is24HourFormat(PuduBridge.activity) ? 1 : 0;
    String payload = lang + "\t" + region + "\t" + currency + "\t" + tz + "\t" + is24;
    PuduBridge.event(62, tag, payload, 0, null);
  }

  /** The ellipsis of each TEXT_FLOW position code; none for a clipped label. */
  private static final TextUtils.TruncateAt[] CUTS = {
    null, TextUtils.TruncateAt.START, TextUtils.TruncateAt.MIDDLE, TextUtils.TruncateAt.END
  };

  /** The strictness and break codes are the platform's own line-break styles. */
  static void textFlow(TextView label, int lines, int cut, int strictness, int breaks) {
    label.setSingleLine(lines == 1);
    if (lines != 1) label.setMaxLines(lines == 0 ? Integer.MAX_VALUE : lines);
    label.setEllipsize(CUTS[cut]);
    if (Build.VERSION.SDK_INT >= 33) {
      label.setLineBreakStyle(strictness);
      label.setLineBreakWordStyle(breaks);
    }
  }

  static void font(View view, float sizeSp, String pathOrName) {
    if (!(view instanceof TextView)) return;
    TextView tv = (TextView) view;
    Typeface tf = null;
    if (pathOrName != null && !pathOrName.isEmpty()) {
      File f = new File(pathOrName);
      if (f.exists()) {
        tf = Typeface.createFromFile(f);
      } else {
        try {
          tf = Typeface.createFromAsset(PuduBridge.activity.getAssets(), pathOrName);
        } catch (RuntimeException ignored) {
          tf = Typeface.create(pathOrName, Typeface.NORMAL);
        }
      }
    }
    if (tf != null) tv.setTypeface(tf);
    if (sizeSp > 0.0f) tv.setTextSize(sizeSp);
  }

  static void pref(int tag, int op, String key, String val) {
    SharedPreferences prefs = PuduBridge.activity.getSharedPreferences("pudu_prefs", Context.MODE_PRIVATE);
    if (op == 0) {
      String found = prefs.getString(key, "");
      PuduBridge.event(63, tag, found, found.isEmpty() ? 0 : 1, null);
    } else if (op == 1) {
      prefs.edit().putString(key, val).apply();
    } else {
      prefs.edit().remove(key).apply();
    }
  }

  static void inputMode(View view, int kb, int ret, boolean secure, int autocap, boolean correct, int limit) {
    if (!(view instanceof EditText)) return;
    EditText edit = (EditText) view;
    int multiLine = edit.getInputType() & InputType.TYPE_TEXT_FLAG_MULTI_LINE;
    int type;
    switch (kb) {
      case 1: type = InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_VARIATION_EMAIL_ADDRESS; break;
      case 2: type = InputType.TYPE_CLASS_NUMBER; break;
      case 3: type = InputType.TYPE_CLASS_PHONE; break;
      case 4: type = InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_VARIATION_URI; break;
      case 5: type = InputType.TYPE_CLASS_NUMBER | InputType.TYPE_NUMBER_FLAG_DECIMAL; break;
      default: type = InputType.TYPE_CLASS_TEXT; break;
    }
    if (secure) {
      type = (type & InputType.TYPE_MASK_CLASS) == InputType.TYPE_CLASS_NUMBER
        ? (InputType.TYPE_CLASS_NUMBER | InputType.TYPE_NUMBER_VARIATION_PASSWORD)
        : (InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_VARIATION_PASSWORD);
    } else if ((type & InputType.TYPE_MASK_CLASS) == InputType.TYPE_CLASS_TEXT) {
      if (autocap == 1) type |= InputType.TYPE_TEXT_FLAG_CAP_WORDS;
      else if (autocap == 2) type |= InputType.TYPE_TEXT_FLAG_CAP_SENTENCES;
      else if (autocap == 3) type |= InputType.TYPE_TEXT_FLAG_CAP_CHARACTERS;
      type |= correct ? InputType.TYPE_TEXT_FLAG_AUTO_CORRECT : InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS;
      type |= multiLine;
    }
    edit.setInputType(type);
    limited(edit, limit);
    if (secure) edit.setTransformationMethod(PasswordTransformationMethod.getInstance());
    int ime = EditorInfo.IME_ACTION_UNSPECIFIED;
    switch (ret) {
      case 1: ime = EditorInfo.IME_ACTION_DONE; break;
      case 2: ime = EditorInfo.IME_ACTION_NEXT; break;
      case 3: ime = EditorInfo.IME_ACTION_SEARCH; break;
      case 4: ime = EditorInfo.IME_ACTION_SEND; break;
      case 5: ime = EditorInfo.IME_ACTION_GO; break;
      default: break;
    }
    edit.setImeOptions(ime);
  }

  /* Replaces only the length filter, keeping any other filter on the field; 0 removes it. */
  static void limited(EditText edit, int limit) {
    ArrayList<InputFilter> kept = new ArrayList<>();
    for (InputFilter filter : edit.getFilters()) {
      if (!(filter instanceof InputFilter.LengthFilter)) kept.add(filter);
    }
    if (limit > 0) kept.add(new InputFilter.LengthFilter(limit));
    edit.setFilters(kept.toArray(new InputFilter[0]));
  }

  @SuppressWarnings("deprecation")
  static void announce(String message) {
    if (PuduBridge.surface != null && message != null && !message.isEmpty()) {
      PuduBridge.surface.announceForAccessibility(message);
    }
  }

  static void a11yQuery(int tag) {
    int flags = 0;
    float animScale = Settings.Global.getFloat(PuduBridge.activity.getContentResolver(), Settings.Global.ANIMATOR_DURATION_SCALE, 1.0f);
    if (animScale == 0.0f) flags |= 1;
    if (Build.VERSION.SDK_INT >= 31 && PuduBridge.activity.getResources().getConfiguration().fontWeightAdjustment > 0) flags |= 2;
    AccessibilityManager am = (AccessibilityManager) PuduBridge.activity.getSystemService(Context.ACCESSIBILITY_SERVICE);
    if (am != null && am.isTouchExplorationEnabled()) flags |= 4;
    int fontScalePermille = Math.round(PuduBridge.activity.getResources().getConfiguration().fontScale * 1000.0f);
    PuduBridge.event(64, tag, "", flags, new int[] { fontScalePermille });
  }
}
