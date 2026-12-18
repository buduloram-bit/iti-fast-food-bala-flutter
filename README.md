# ITI FAST FOOD BALA — Flutter App

This repository contains the Flutter customer app and owner dashboard for ITI FAST FOOD BALA.

## Included features
- Customer registration/login, food menu, cart, checkout, order history and status. Customer orders appear in Owner Dashboard as Pending Confirmation; Owner can Confirm or Reject.
- Prime ₹149 and Prime Plus ₹199 memberships with owner approval.
- Home Delivery only when food subtotal is strictly above ₹200; non-members pay ₹20 delivery.
- UPI reference capture and manual Owner payment verification (UTR/screenshot alone is not proof).
- Owner dashboard, shop open/close, delivery toggle, welcome message, menu management, orders, memberships, payment settings, kitchen display and daily ledger. Only Owner-confirmed orders enter Kitchen; UPI orders also require Owner payment verification first.
- Owner tools: offline/manual billing, Hindi voice dictation, Udhaar ledger, stock list, sales reports, monthly ranking and reward status, shop-opening register, staff attendance, customer feedback, notifications, JSON backup/restore and Bluetooth thermal printer test/print/reprint.
- Optional Auto Print for new orders created after the setting is enabled, once the printer is connected; online orders print only after payment verification.

## Firebase setup
1. Use Firebase project `iti-fast-food-bala-9e52c`. Keep `google-services.json` at repository root.
2. Enable Email/Password in Firebase Authentication. No OTP is used.
3. Confirm Owner Auth UID is `ew8DK3B6dEhvwZXnkDTKrroducx1`. Firestore rules use this UID.
4. Create Firestore Database.
5. Deploy rules and indexes from repository root:

```bash
npm install -g firebase-tools
firebase login
firebase use iti-fast-food-bala-9e52c
firebase deploy --only firestore:rules,firestore:indexes
```

6. Log in as Owner and open Menu Management once. It seeds the 10 default menu items and creates `counters/orders` if missing.
7. In Owner Dashboard > Payment QR & UPI Management, save the shop UPI ID. Checkout and Membership read this setting.
8. Pair MPrinter MPT-II in Android Bluetooth Settings, then open Owner Dashboard > All Business Tools > Bluetooth Printer and connect it.

## Build on GitHub
Push the contents of this folder to the repository's `main` branch. GitHub Actions creates Android platform files, installs packages, builds the release APK and uploads it as the `ITI-FAST-FOOD-BALA-APK` artifact. Open Actions > latest successful run > Artifacts to download it.

## Important operational notes
- Owner must verify real money received in PhonePe/UPI before confirming online payments.
- Customer ranking is based on verified online UPI/online orders only; Owner publishes the current month's ranking and marks the top-three rewards as given.
- Voice billing uses Android speech recognition to fill the item-details field; Owner must review the recognized text and amount before saving.
- Sales reports include today, this month and all-time totals for verified online orders and offline/manual bills.
- Bluetooth printing requires Android Bluetooth permissions, a paired compatible ESC/POS 58mm printer, and an active in-app connection. Printer compatibility can vary by firmware.
- This repository has not been compiled in this editing environment. Use the included GitHub Actions build as the first full dependency/Gradle compile check before installing the APK.
- In-app notifications are included; FCM push/SMS/WhatsApp are not configured.
- Advance Order supports future dates/times up to 30 days ahead in the 4 PM–8 PM shop window. Owner must confirm capacity.
- Backup/Restore is manual JSON copy/paste; keep backups private.
- Stock quantities are manually managed; ingredient-level automatic stock deduction is not yet enabled.
- For production-grade price validation and payment confirmation, move sensitive order creation and payment verification to trusted server-side code/Cloud Functions.


## Consolidated Master Plan
See `MASTER_PLAN_IMPLEMENTATION_HI.md` for the complete feature map, fixed business rules, setup steps and known limitations. The GitHub Actions workflow builds the Android APK only.
