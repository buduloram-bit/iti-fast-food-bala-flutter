Firebase Setup — ITI FAST FOOD BALA
Project details already present in this ZIP
Firebase project ID: iti-fast-food-bala-9e52c
Android package: com.itifastfoodbala.app
Firebase Android config file: google-services.json
Owner email used by the app: buduloram@gmail.com
Owner UID used by the existing app and Firestore rules: ew8DK3B6dEhvwZXnkDTKrroducx1
Do not share the Owner password. Keep google-services.json in the project root; the GitHub workflow copies it into android/app/ after generating Android files.
One-time Firebase requirements
In Firebase Authentication, enable Email/Password sign-in. No OTP flow is used by this app.
Confirm that the existing Owner Auth account has the exact UID shown above. If the Owner account was deleted/re-created and its UID changed, update the ownerUid constants in the Dart pages and isOwner() in firestore.rules to the new UID.
Create/enable Cloud Firestore in the same project and choose the required region. Existing app data should not be deleted.
Deploy the rules and indexes from this project root using Firebase CLI:
npm install -g firebase-tools
firebase login
firebase use iti-fast-food-bala-9e52c
firebase deploy --only firestore:rules,firestore:indexes
If firebase use says the project is not linked, run firebase use --add and select iti-fast-food-bala-9e52c.
Important order-counter setup
The Owner opens Menu Management once after login. The app seeds the default menu and creates counters/orders with lastNumber: 0 if it is missing. This is required before customers can place orders. Do not manually reset this counter after orders have been created; duplicate order numbers may result.
Firestore collections used by the current app
users/{uid} — customer profile
menu_items/{itemId} — menu and availability
shop_config/settings — shop open/closed, delivery, welcome text, UPI and menu seed flag. Checkout and membership screens read the saved UPI ID from this document.
counters/orders — sequential order counter
orders/{orderId} — orders and payment/order status
subscription_requests/{requestId} — customer Prime/Prime Plus requests
subscriptions/{customerUid} — approved membership
daily_ledger/{entryId} — owner daily accounts
offline_bills/{billId} — offline/manual bills (Owner only)
udhaar_entries/{entryId} — customer credit ledger (Owner only)
udhaar_payments/{paymentId} — each received Udhaar payment and history (Owner only)
inventory/{itemId} — stock and quantity (Owner only)
staff_opening_logs/{entryId} — shop opening responsibility register
staff_attendance/{entryId} — staff check-in/check-out history (Owner only)
customer_feedback/{feedbackId} — customer-submitted ratings and feedback
monthly_rankings/{monthId} — Owner-published monthly ranking visible to signed-in customers
notifications/{notificationId} — Owner broadcast/personal messages and automatic payment/order status notifications
Membership and delivery calculations
Prime costs ₹149. Free delivery; ₹10 off when food subtotal is ₹200 or more.
Prime Plus costs ₹199. Free delivery; ₹20 off when food subtotal is strictly greater than ₹100.
Non-members pay ₹20 delivery charge.
Home Delivery requires food subtotal strictly greater than ₹200 and UPI online payment. No Cash on Delivery.
A UTR is only a reference. The Owner must verify actual receipt in their UPI/PhonePe app before confirming an online order.
Security notes
Rules allow customers to create only their own orders and read only their own orders.
Only the configured Owner UID can verify payments, change order status, edit menu/settings, approve memberships, and access the daily ledger.
Firestore rules cannot independently verify a UPI payment or guarantee that client-calculated menu prices are genuine. The Owner must verify the UPI payment manually. For production-grade price validation and trusted order numbering, move order creation and pricing to a trusted Cloud Function/server.
This app currently stores menu image bytes in Firestore (limited by its existing code). Do not upload very large images.
Build APK from GitHub Actions
Push the complete project to the repository's main branch, or open Actions and manually run the workflow. When the workflow succeeds, open its run, find Artifacts, and download ITI-FAST-FOOD-BALA-APK.
The current GitHub Actions workflow generates the Android platform folder during the build and creates a release APK. It does not build the web version. A successful workflow is the first compile check; install and test the APK on the phone before using it in production.
Advance Orders and Notifications
Checkout में Advance Order चुना जा सकता है; तारीख और समय भविष्य का होना चाहिए और दुकान के तय समय शाम 4:00 से रात 8:00 के बीच होना चाहिए।
दुकान बंद होने पर सामान्य तत्काल ऑर्डर नहीं लिया जाएगा; Advance Order चुना हो तो अनुरोध स्वीकार किया जा सकता है। Owner को अनुरोधित समय की उपलब्धता अलग से जाँचनी चाहिए।
Printer Settings में New Verified Orders Auto Print ON करने पर setting enable होने के बाद आने वाले orders auto-print होते हैं; unverified online orders print नहीं होते। Manual Print/Reprint अलग से उपलब्ध है।
Customer Home Screen का bell Notifications page खोलता है। Owner Dashboard > Notification Center से सभी ग्राहकों (UID खाली) या किसी एक Customer UID को संदेश भेज सकता है। Payment verification और order status बदलने पर in-app notification अपने आप बनती है। ये in-app notifications हैं, SMS/FCM push notifications नहीं।
Additional Owner Tools
Owner Dashboard > All Business Tools includes offline/voice billing, Udhaar, stock, sales summary, monthly ranking publish, shop opening register, Bluetooth printer and feedback review. Pair the MPrinter MPT-II in Android Bluetooth settings first. Voice recognition depends on the Android speech service and must be reviewed before saving a bill.
Backup, notifications and operational limits
Owner Dashboard > Backup & Restore से JSON backup clipboard में copy करें; इसे सुरक्षित रखें। Restore JSON paste करके documents merge करता है, पुराने extra documents delete नहीं करता।
Customer bell in-app notifications दिखाता है। Owner Notification Center से broadcast या UID-specific message भेज सकता है। Status/payment verification पर automatic in-app messages बनते हैं। FCM push/SMS/WhatsApp शामिल नहीं हैं।
Printer Settings में Auto Print ON करने के बाद आने वाले orders connect printer पर print होते हैं; online payment पहले VERIFIED होना चाहिए। Manual Print/Reprint उपलब्ध है।
Voice Billing speech-to-text dictation है; Owner को item/quantity और total जाँचकर bill save करना है।
Inventory अभी manual stock update है; recipe-based automatic ingredient deduction लागू नहीं है।
GitHub upload clarification
Upload the contents of iti-fast-food-bala-flutter-main directly into the repository root; do not upload an extra enclosing folder.
This source ZIP intentionally does not include an android/ directory. The GitHub Actions workflow runs flutter create --platforms=android ... to generate it before building.
Do not create an empty android/ folder manually.
.gitignore excludes local build output and machine-specific Android files. analysis_options.yaml enables the standard Flutter lint configuration.
pubspec.lock is generated by flutter pub get in the GitHub Actions build; do not create an empty lock file manually.
