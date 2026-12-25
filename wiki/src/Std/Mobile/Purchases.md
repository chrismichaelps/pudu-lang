# Std.Mobile.Purchases

- Mirror: `packages/pudu/v0.1/lib/Std/Mobile/Purchases.pudu`
- Layer: Mobile Commerce Services (depends on `Std.Mobile.Stream`)

## Purpose

Manages native StoreKit (iOS) and Google Play Billing (Android) product catalog queries (`IAP_QUERY = 187` / `View.IapProducts = 98`), purchases (`IAP_PURCHASE = 188` / `View.IapPurchased = 99`), and purchase restoration (`IAP_RESTORE = 189`).

## Refusals (#1301)

The Android host links no store. The three purchase requests (query, purchase and restore) answer `Unavailable` with `Unsupported`, through [[Std Mobile Unavailable]] and [[PuduRefusal]]. An empty product list is still an answer with no entries.

## Grill Log

- **Q:** How are catalog entries formatted in `View.IapProducts`?
  **A:** Resolved. Newline-separated records of `productId\ttitle\tprice\tdescription`.

## Referenced by

[[src/Std/_MOC]]
