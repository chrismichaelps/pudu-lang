package org.pudu;

import android.app.Activity;
import android.content.Intent;

/** Barcode and QR code scanner bridge; emits SCANNED (79) with payload or "". */
final class PuduScan {
  static final int SCANNED = 79;
  static final int REQUEST_SCAN = 4729;
  private static int pendingTag = -1;

  private PuduScan() {}

  static void scan(int tag, int formatsMask) {
    if (PuduBridge.activity == null) {
      PuduBridge.event(SCANNED, tag, "", 0, null);
      return;
    }
    Intent intent = new Intent("com.google.zxing.client.android.SCAN");
    if ((formatsMask & 1) != 0 && formatsMask == 1) {
      intent.putExtra("SCAN_MODE", "QR_CODE_MODE");
    }
    if (intent.resolveActivity(PuduBridge.activity.getPackageManager()) == null) {
      PuduBridge.event(SCANNED, tag, "", 0, null);
      return;
    }
    pendingTag = tag;
    PuduBridge.activity.startActivityForResult(intent, REQUEST_SCAN);
  }

  static boolean onActivityResult(int requestCode, int resultCode, Intent data) {
    if (requestCode != REQUEST_SCAN || pendingTag < 0) return false;
    int tag = pendingTag;
    pendingTag = -1;
    String payload = (resultCode == Activity.RESULT_OK && data != null) ? data.getStringExtra("SCAN_RESULT") : "";
    PuduBridge.event(SCANNED, tag, payload != null ? payload : "", 0, null);
    return true;
  }
}
