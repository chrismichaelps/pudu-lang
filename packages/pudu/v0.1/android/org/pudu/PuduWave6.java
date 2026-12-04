package org.pudu;

import android.app.Activity;
import android.content.ContentProviderOperation;
import android.content.ContentResolver;
import android.database.Cursor;
import android.graphics.Typeface;
import android.os.Build;
import android.os.VibrationEffect;
import android.os.Vibrator;
import android.provider.CalendarContract;
import android.provider.ContactsContract;
import android.text.format.DateFormat;
import android.view.View;
import android.view.WindowManager;
import java.io.File;
import java.util.ArrayList;
import java.util.Currency;
import java.util.HashMap;
import java.util.Locale;
import java.util.Map;
import java.util.TimeZone;

final class PuduWave6 {
  private static final int EVENT_COMPLETED = 47;
  private static final int EVENT_CONTACTS_LIST = 102;
  private static final int EVENT_CALENDAR_EVENTS = 103;
  private static final int EVENT_LOCALE_INFO = 104;
  private static final int EVENT_FONT_LOADED = 105;

  private static final Map<String, Typeface> customFonts = new HashMap<>();

  static void keepAwake(Activity activity, boolean enabled) {
    activity.runOnUiThread(() -> {
      if (enabled) activity.getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
      else activity.getWindow().clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
    });
  }

  static void contactsQuery(Activity activity, int tag, int limit, String query) {
    new Thread(() -> {
      StringBuilder sb = new StringBuilder();
      String needle = query == null ? "" : query.toLowerCase(Locale.ROOT);
      int count = 0;
      try {
        ContentResolver cr = activity.getContentResolver();
        Cursor c = cr.query(ContactsContract.CommonDataKinds.Phone.CONTENT_URI,
            new String[]{ContactsContract.CommonDataKinds.Phone.CONTACT_ID,
                ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME,
                ContactsContract.CommonDataKinds.Phone.NUMBER}, null, null, null);
        if (c != null) {
          while (c.moveToNext() && (limit <= 0 || count < limit)) {
            String id = c.getString(0);
            String name = c.getString(1);
            String phone = c.getString(2);
            if (!needle.isEmpty() && (name == null || !name.toLowerCase(Locale.ROOT).contains(needle))) continue;
            if (sb.length() > 0) sb.append('\n');
            sb.append(id == null ? "" : id).append('\t')
              .append(name == null ? "" : name).append('\t')
              .append(phone == null ? "" : phone).append('\t');
            count++;
          }
          c.close();
        }
      } catch (Throwable ignored) {}
      PuduBridge.event(EVENT_CONTACTS_LIST, tag, sb.toString(), 0, null);
    }).start();
  }

  static void contactsAdd(Activity activity, int tag, String given, String family, String phone, String email) {
    new Thread(() -> {
      boolean ok = false;
      try {
        ArrayList<ContentProviderOperation> ops = new ArrayList<>();
        ops.add(ContentProviderOperation.newInsert(ContactsContract.RawContacts.CONTENT_URI)
            .withValue(ContactsContract.RawContacts.ACCOUNT_TYPE, null)
            .withValue(ContactsContract.RawContacts.ACCOUNT_NAME, null).build());
        ops.add(ContentProviderOperation.newInsert(ContactsContract.Data.CONTENT_URI)
            .withValueBackReference(ContactsContract.Data.RAW_CONTACT_ID, 0)
            .withValue(ContactsContract.Data.MIMETYPE, ContactsContract.CommonDataKinds.StructuredName.CONTENT_ITEM_TYPE)
            .withValue(ContactsContract.CommonDataKinds.StructuredName.GIVEN_NAME, given)
            .withValue(ContactsContract.CommonDataKinds.StructuredName.FAMILY_NAME, family).build());
        if (phone != null && !phone.isEmpty()) {
          ops.add(ContentProviderOperation.newInsert(ContactsContract.Data.CONTENT_URI)
              .withValueBackReference(ContactsContract.Data.RAW_CONTACT_ID, 0)
              .withValue(ContactsContract.Data.MIMETYPE, ContactsContract.CommonDataKinds.Phone.CONTENT_ITEM_TYPE)
              .withValue(ContactsContract.CommonDataKinds.Phone.NUMBER, phone).build());
        }
        if (email != null && !email.isEmpty()) {
          ops.add(ContentProviderOperation.newInsert(ContactsContract.Data.CONTENT_URI)
              .withValueBackReference(ContactsContract.Data.RAW_CONTACT_ID, 0)
              .withValue(ContactsContract.Data.MIMETYPE, ContactsContract.CommonDataKinds.Email.CONTENT_ITEM_TYPE)
              .withValue(ContactsContract.CommonDataKinds.Email.ADDRESS, email).build());
        }
        activity.getContentResolver().applyBatch(ContactsContract.AUTHORITY, ops);
        ok = true;
      } catch (Throwable ignored) {}
      PuduBridge.event(EVENT_COMPLETED, tag, "", ok ? 1 : 0, null);
    }).start();
  }

  static void contactsDelete(Activity activity, int tag, String contactId) {
    new Thread(() -> {
      boolean ok = false;
      try {
        int deleted = activity.getContentResolver().delete(
            ContactsContract.RawContacts.CONTENT_URI,
            ContactsContract.RawContacts.CONTACT_ID + "=?",
            new String[]{contactId});
        ok = deleted > 0;
      } catch (Throwable ignored) {}
      PuduBridge.event(EVENT_COMPLETED, tag, "", ok ? 1 : 0, null);
    }).start();
  }

  static void calendarQuery(Activity activity, int tag, int startSec, int endSec) {
    new Thread(() -> {
      StringBuilder sb = new StringBuilder();
      try {
        long startMs = (startSec & 0xffffffffL) * 1000L;
        long endMs = (endSec & 0xffffffffL) * 1000L;
        Cursor c = activity.getContentResolver().query(
            CalendarContract.Events.CONTENT_URI,
            new String[]{CalendarContract.Events._ID, CalendarContract.Events.TITLE,
                CalendarContract.Events.DTSTART, CalendarContract.Events.DTEND, CalendarContract.Events.EVENT_LOCATION},
            CalendarContract.Events.DTSTART + ">=? AND " + CalendarContract.Events.DTSTART + "<=?",
            new String[]{String.valueOf(startMs), String.valueOf(endMs)}, null);
        if (c != null) {
          while (c.moveToNext()) {
            if (sb.length() > 0) sb.append('\n');
            sb.append(c.getString(0)).append('\t')
              .append(c.getString(1) == null ? "" : c.getString(1)).append('\t')
              .append(c.getLong(2) / 1000L).append('\t')
              .append(c.getLong(3) / 1000L).append('\t')
              .append(c.getString(4) == null ? "" : c.getString(4));
          }
          c.close();
        }
      } catch (Throwable ignored) {}
      PuduBridge.event(EVENT_CALENDAR_EVENTS, tag, sb.toString(), 0, null);
    }).start();
  }

  static void calendarDelete(Activity activity, int tag, String eventId) {
    new Thread(() -> {
      boolean ok = false;
      try {
        int deleted = activity.getContentResolver().delete(
            CalendarContract.Events.CONTENT_URI,
            CalendarContract.Events._ID + "=?",
            new String[]{eventId});
        ok = deleted > 0;
      } catch (Throwable ignored) {}
      PuduBridge.event(EVENT_COMPLETED, tag, "", ok ? 1 : 0, null);
    }).start();
  }

  @SuppressWarnings("deprecation")
  static void hapticPlay(Activity activity, int kind) {
    try {
      Vibrator v = (Vibrator) activity.getSystemService(Activity.VIBRATOR_SERVICE);
      if (v == null || !v.hasVibrator()) return;
      if (Build.VERSION.SDK_INT >= 29) {
        int eff = VibrationEffect.EFFECT_CLICK;
        if (kind == 0 || kind == 1 || kind == 5) eff = VibrationEffect.EFFECT_TICK;
        else if (kind == 3 || kind == 4) eff = VibrationEffect.EFFECT_HEAVY_CLICK;
        else if (kind == 6 || kind == 7 || kind == 8) eff = VibrationEffect.EFFECT_DOUBLE_CLICK;
        v.vibrate(VibrationEffect.createPredefined(eff));
      } else {
        v.vibrate(kind == 3 ? 35 : 15);
      }
    } catch (Throwable ignored) {}
  }

  static void localeQuery(Activity activity, int tag) {
    Locale loc = Locale.getDefault();
    String lang = loc.toLanguageTag();
    String region = loc.getCountry();
    String currency = "USD";
    try { currency = Currency.getInstance(loc).getCurrencyCode(); } catch (Throwable ignored) {}
    String tz = TimeZone.getDefault().getID();
    boolean is24 = DateFormat.is24HourFormat(activity);
    boolean isMetric = !("US".equals(region) || "LR".equals(region) || "MM".equals(region));
    boolean isRtl = activity.getResources().getConfiguration().getLayoutDirection() == View.LAYOUT_DIRECTION_RTL;
    int flags = (is24 ? 1 : 0) | (isMetric ? 2 : 0) | (isRtl ? 4 : 0);
    PuduBridge.event(EVENT_LOCALE_INFO, tag, lang + "\t" + region + "\t" + currency + "\t" + tz, flags, null);
  }

  static void fontLoad(Activity activity, int tag, String family, String path) {
    boolean ok = false;
    try {
      File f = new File(path);
      Typeface tf = f.exists() ? Typeface.createFromFile(f) : Typeface.createFromAsset(activity.getAssets(), path);
      if (tf != null) {
        customFonts.put(family, tf);
        ok = true;
      }
    } catch (Throwable ignored) {}
    PuduBridge.event(EVENT_FONT_LOADED, tag, family == null ? "" : family, ok ? 1 : 0, null);
  }
}
