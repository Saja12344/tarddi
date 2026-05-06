# ترددي - MVP تتبع الباصات

تطبيق MVP لتتبع الباصات الترددية لحظياً داخل نطاق جغرافي محدد، بالاعتماد على هاتف السائق كمصدر للموقع، مع تطبيق للركاب، تطبيق للسائقين، ولوحة تحكم إدارية مبنية بواجهة Flutter Web.

## المكونات

- **Passenger App**: خريطة حية، فلترة الخطوط، تفاصيل الخط والمحطات، المفضلة، وتنبيهات اقتراب الباص.
- **Driver App**: دخول برقم/كود السائق، اختيار الباص، بدء/إيقاف الرحلة، وإرسال الموقع إلى Firestore.
- **Admin Panel**: إدارة ومراقبة الباصات والخطوط والسائقين، وخريطة/قائمة حية لحالة الباصات.

## هيكل المستودع

```text
lib/
  main.dart
  src/
    app/                 اختيار تجربة التشغيل: راكب / سائق / إدارة
    features/
      passenger/          شاشة الخريطة الرئيسية للراكب
      driver/             شاشة تتبع السائق
      admin/              لوحة الإدارة الأولية
    shared/               النماذج ومنطق ETA
    theme/                الثيم وRTL
docs/
  firestore-schema.md     مخطط قاعدة البيانات
  eta-geofencing.md       منطق ETA والتحقق الجغرافي
firebase/
  firestore.rules         قواعد أمان Firestore الأولية
```

## التشغيل المقترح

> هذا المستودع يحتوي حالياً على scaffold أولي. بعد تثبيت Flutter وربط Firebase، شغل:

```bash
flutter create .
flutter pub get
flutter run --dart-define=APP_ROLE=passenger
flutter run --dart-define=APP_ROLE=driver
flutter run -d chrome --dart-define=APP_ROLE=admin --dart-define=ADMIN_PASSWORD=change-me
```

القيم المدعومة لـ `APP_ROLE`:

- `passenger`
- `driver`
- `admin`

## Firebase

1. أنشئ مشروع Firebase.
2. فعّل Authentication وFirestore وFCM.
3. أضف ملفات Firebase الناتجة عبر FlutterFire CLI:

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

4. راجع `docs/firestore-schema.md` ثم انشر قواعد Firestore:

```bash
firebase deploy --only firestore:rules
```

## ملاحظات MVP

- التتبع في الخلفية على iOS/Android يحتاج إعدادات native permissions وشرح استخدام الموقع دائماً.
- حساب ETA الحالي تقديري ويعتمد على مسافة Haversine وسرعة الباص أو سرعة افتراضية؛ يمكن لاحقاً تحسينه ببيانات تاريخية وحركة الطريق.
- Google Maps وFirebase Blaze وApple Developer Account تكاليف خارجية تقع على مالك المشروع.
