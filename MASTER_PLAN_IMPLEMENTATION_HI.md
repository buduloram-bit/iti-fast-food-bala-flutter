# ITI FAST FOOD BALA — Consolidated Master Plan and Project Guide

This is the consolidated implementation guide for the Flutter project. The app is one Android APK with Customer and Owner experiences; Kitchen Display is an Owner-accessible landscape page.

## Customer side
- Welcome Home screen and Owner-editable welcome text (approved Hinglish verse is the default).
- Food menu with item photos, price, availability, add/edit/remove controls on Owner side.
- Cart, quantity changes, checkout summary, customer name/mobile and delivery address.
- Pickup and Home Delivery. Home Delivery is allowed only when food subtotal is strictly greater than ₹200 and Owner has enabled delivery.
- Non-member delivery charge ₹20. Prime ₹149: free delivery and ₹10 off when subtotal is at least ₹200. Prime Plus ₹199: free delivery and ₹20 off when subtotal is strictly greater than ₹100.
- Home Delivery payment is online UPI only. Customer enters UTR/reference; Owner verifies actual receipt in PhonePe/UPI before accepting. UTR or screenshot alone is not proof.
- My Order Status / History, membership request/status, monthly ranking/reward, feedback, and in-app notifications.
- Advance Order date/time picker: future date/time, up to 30 days ahead, between 4 PM and 8 PM. Owner must confirm capacity/availability.

## Owner side
- Owner login is the configured Firebase Auth account. Email shown in setup is buduloram@gmail.com. Never store or publish the password.
- Shop Open/Closed, Home Delivery ON/OFF, customer welcome text, UPI ID/QR configuration.
- Orders list, manual payment verification, order status updates and customer in-app notifications.
- Menu management, Prime/Prime Plus request approval, Kitchen Display.
- Daily cash/PhonePe ledger with opener and entry-person names.
- Offline/manual bill, speech-to-text dictation, Udhaar entry and payment collection.
- Stock quantity management, sales reports (verified online + offline bill totals), customer ranking and reward tracking, shop opening register, staff attendance, feedback review.
- MPrinter MPT-II Bluetooth pairing, test print, manual print/reprint, and optional auto-print for orders created after Auto Print is enabled. Unverified online orders are not printed to kitchen.
- Firestore JSON backup/restore via copy/paste. Keep the exported backup private; it contains customer and business records.

## Kitchen
- Kitchen Display is opened from Owner Dashboard. Orders are gated by payment verification for online orders; statuses include NEW, PREPARING, READY, COMPLETED, CANCELLED.

## Fixed business rules
- Memberships are 365 days after Owner approval.
- Home Delivery threshold is strictly greater than ₹200, including for members.
- Prime discount: subtotal >= ₹200 gives flat ₹10; Prime Plus: subtotal > ₹100 gives flat ₹20. Discounts do not scale with bill size.
- Non-member Home Delivery fee ₹20; members have free delivery.
- No Cash on Delivery. Delivery orders require UPI and Owner verification.
- Customer monthly ranking counts verified online UPI/online orders only; offline and Udhaar bills are excluded. Rank 1 reward: 3 food items; ranks 2 and 3: Single Egg Pouch. Owner marks reward given.
- Shop's stated operating window is 4 PM–8 PM. The app has Owner-controlled Shop Open/Closed and advance scheduling in that window.

## Firebase collections
`users`, `menu_items`, `shop_config`, `counters`, `orders`, `subscription_requests`, `subscriptions`, `daily_ledger`, `offline_bills`, `udhaar_entries`, `udhaar_payments`, `inventory`, `staff_opening_logs`, `staff_attendance`, `customer_feedback`, `monthly_rankings`, `notifications`.

## Important limits / production notes
- Notifications are in-app Firestore notifications; push notifications (FCM), SMS and WhatsApp are not configured.
- Voice Billing currently uses Android speech-to-text dictation into the bill item/details field. Owner must verify item quantities and total before saving; it is not a hands-free payment/order automation engine.
- Stock is manually updated; ingredient-level automatic stock deduction and automatic menu unavailability based on recipes require recipe mapping and are not enabled yet.
- Backup/restore uses JSON text copied to clipboard/pasted by Owner. It is not scheduled cloud backup; Restore merges existing documents and does not delete extra records.
- UPI is manually verified by Owner. Client-side code and Firestore rules cannot independently prove a bank payment. Production-grade pricing/order sequence should move to trusted Cloud Functions.
- MPrinter Bluetooth support depends on Android pairing, OS permissions and the printer's ESC/POS compatibility. Test on the actual MPT-II device.
- Flutter SDK is not present in the editing environment. GitHub Actions is the compile test; do not treat the ZIP as a verified APK until the workflow succeeds and the installed APK is tested on a phone/tablet.

## GitHub build
1. Extract this ZIP and upload the contents of `iti-fast-food-bala-flutter-main/` to the repository root.
2. Commit to `main` or run Actions > Build ITI FAST FOOD BALA Android APK > Run workflow.
3. Download the `ITI-FAST-FOOD-BALA-APK` artifact after a green workflow.
4. Deploy Firestore rules/indexes from the project root using Firebase CLI (see `docs/FIREBASE_SETUP_HI.md`).
