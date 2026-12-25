package org.pudu;

import android.content.Context;
import android.content.SharedPreferences;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

/** Events that may arrive while no activity exists. One is sent at once when
 *  the program runs; otherwise it is kept in private preferences until the
 *  program next starts, the latest of a kind and text replacing the earlier.
 *  Receivers and jobs run on the main thread, as `flush` does. */
final class PuduLater {
  private static final String KEPT = "org.pudu.later", ORDER = "order";

  private PuduLater() {}

  private static SharedPreferences kept(Context context) {
    return context.getSharedPreferences(KEPT, Context.MODE_PRIVATE);
  }

  static void deliver(Context context, int kind, int tag, String text, int detail) {
    if (PuduBridge.activity != null) {
      PuduBridge.main.post(() -> PuduBridge.event(kind, tag, text, detail, null));
      return;
    }
    SharedPreferences store = kept(context);
    long order = store.getLong(ORDER, 0) + 1;
    store.edit().putLong(ORDER, order).putString(kind + "\t" + text, order + "\t" + tag + "\t" + detail).apply();
  }

  /** Sends what was kept, oldest first, and forgets it. */
  static void flush() {
    SharedPreferences store = kept(PuduBridge.activity);
    List<Waiting> waiting = new ArrayList<>();
    for (Map.Entry<String, ?> entry : store.getAll().entrySet()) {
      if (!entry.getKey().equals(ORDER)) waiting.add(new Waiting(entry.getKey(), (String) entry.getValue()));
    }
    if (waiting.isEmpty()) return;
    store.edit().clear().apply();
    waiting.sort((one, other) -> Long.compare(one.order, other.order));
    for (Waiting each : waiting) PuduBridge.event(each.kind, each.tag, each.text, each.detail, null);
  }

  /** One kept event, read from its key and value. */
  private static final class Waiting {
    final int kind, tag, detail;
    final long order;
    final String text;

    Waiting(String key, String value) {
      int split = key.indexOf('\t');
      String[] numbers = value.split("\t");
      kind = Integer.parseInt(key.substring(0, split));
      text = key.substring(split + 1);
      order = Long.parseLong(numbers[0]);
      tag = Integer.parseInt(numbers[1]);
      detail = Integer.parseInt(numbers[2]);
    }
  }
}
