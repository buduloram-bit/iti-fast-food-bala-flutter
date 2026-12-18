# ITI FAST FOOD BALA - Build Fix Notes

इस ZIP में मूल Flutter project पर ये सुधार किए गए हैं:

1. `blue_thermal_printer` की जगह `pos_universal_printer` का Blue Thermal compatibility API लगाया गया है। पुराना plugin Dart SDK compatibility और Android Gradle namespace समस्याएँ पैदा कर सकता था।
2. Printer screen अब Android Bluetooth Settings में paired MPrinter का MAC address लेकर connect करती है। Receipt और test print में नए compatibility API के size/alignment values इस्तेमाल होते हैं।
3. Kitchen Display में Firestore data को सुरक्षित तरीके से `Map<String, dynamic>` में normalize किया गया है; null या non-map value पर crash नहीं होना चाहिए।
4. Checkout में `Wrap` से invalid `mainAxisSize` argument हटाया गया है।
5. `pubspec.yaml` से पुराने printer और अब इस्तेमाल न होने वाले `permission_handler` dependency हटाए गए; maintained printer dependency जोड़ी गई है।
6. GitHub Actions workflow में Java 17, Flutter dependency install, Dart formatting, analyzer, APK artifact और GitHub Pages steps व्यवस्थित किए गए हैं। अनावश्यक NDK install step हटाया गया है।
7. `.gitignore` जोड़ा गया है।

## Build verification

इस editing environment में Flutter/Dart SDK उपलब्ध नहीं था, इसलिए यहाँ `flutter pub get`, `flutter analyze` और वास्तविक APK build execute नहीं किए जा सके। GitHub पर ZIP extract करके project files को repository की `main` branch में upload/commit करें, फिर **Actions** में workflow run करें। APK तभी verified माना जाएगा जब Actions का पूरा build सफल हो और `ITI-FAST-FOOD-BALA-APK` artifact उपलब्ध हो।

## Bluetooth printer

MPrinter MPT-II को पहले Android Bluetooth Settings में pair करें। Paired device का MAC address लेकर Owner Dashboard → All Business Tools → Bluetooth Printer में डालें और Connect दबाएँ।
