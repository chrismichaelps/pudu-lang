package org.pudu;

/** Requests the platform cannot serve. Each is answered with UNAVAILABLE:
 *  the request's tag, why as the detail, and the request's name and subject
 *  as text, separated by a tab. The codes and names match
 *  Std.Mobile.Unavailable. */
final class PuduRefusal {
  static final int UNAVAILABLE = 111;
  static final int UNSUPPORTED = 1, NOT_ALLOWED = 2, DECLINED = 3;
  static final String GEOFENCE = "geofence", BACKGROUND_TASK = "background-task", SCREEN_CAPTURE = "screen-capture",
      PURCHASES = "purchases", BLUETOOTH = "bluetooth", TORCH = "torch";

  private PuduRefusal() {}

  static void send(String request, int tag, String subject, int reason) {
    PuduBridge.event(UNAVAILABLE, tag, request + "\t" + (subject == null ? "" : subject), reason, null);
  }
}
