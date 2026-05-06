# مخطط Firestore المقترح

هذا المخطط مصمم لـ MVP يدعم تطبيق الراكب، تطبيق السائق، ولوحة الإدارة.

## collections

### `lines/{lineId}`

يمثل خطاً ترددياً واحداً.

```json
{
  "nameAr": "المسار الأزرق",
  "colorHex": "#1976D2",
  "isActive": true,
  "createdAt": "serverTimestamp",
  "updatedAt": "serverTimestamp"
}
```

#### `lines/{lineId}/stops/{stopId}`

محطات الخط بترتيب المرور.

```json
{
  "nameAr": "محطة الجامعة",
  "position": "GeoPoint",
  "order": 1,
  "geofenceRadiusMeters": 80,
  "isActive": true
}
```

### `buses/{busId}`

بيانات الباص الثابتة.

```json
{
  "plateNumber": "ABC-1234",
  "displayName": "باص 12",
  "capacity": 30,
  "isActive": true
}
```

### `drivers/{driverId}`

بيانات السائق. في MVP يمكن استخدام `codeHash` بدلاً من كلمة مرور مباشرة.

```json
{
  "name": "سائق 1",
  "phone": "+9665xxxxxxxx",
  "codeHash": "hashed-code",
  "isActive": true
}
```

### `trips/{tripId}`

سجل الرحلات التي يبدأها السائق.

```json
{
  "driverId": "firebase-auth-uid",
  "driverCode": "driver-01",
  "busId": "bus-12",
  "lineId": "blue-line",
  "status": "active",
  "startedAt": "serverTimestamp",
  "endedAt": null
}
```

القيم المدعومة للحالة:

- `active`
- `stopped`
- `offline`

### `busLocations/{busId}`

آخر موقع معروف لكل باص. هذا هو المصدر الرئيسي للخريطة الحية.

```json
{
  "busId": "bus-12",
  "driverId": "firebase-auth-uid",
  "driverCode": "driver-01",
  "lineId": "blue-line",
  "tripId": "trip-id",
  "status": "active",
  "position": "GeoPoint",
  "heading": 120.5,
  "speedKmh": 24.7,
  "updatedAt": "serverTimestamp"
}
```

### `users/{uid}/favorites/{favoriteId}`

مفضلة الراكب.

```json
{
  "type": "stop",
  "lineId": "blue-line",
  "stopId": "stop-01",
  "createdAt": "serverTimestamp"
}
```

القيم المدعومة لـ `type`:

- `line`
- `stop`

### `notificationSubscriptions/{subscriptionId}`

اشتراكات تنبيه اقتراب الباص من محطة.

```json
{
  "uid": "firebase-auth-uid",
  "fcmToken": "token",
  "lineId": "blue-line",
  "stopId": "stop-01",
  "radiusMeters": 250,
  "isActive": true,
  "createdAt": "serverTimestamp"
}
```

## الفهارس المقترحة

- `lines.isActive`
- `lines/{lineId}/stops.order`
- `trips.status + trips.lineId`
- `busLocations.lineId + busLocations.status`
- `notificationSubscriptions.stopId + notificationSubscriptions.isActive`

## ملاحظات تنفيذية

- استخدم `busLocations/{busId}` كوثيقة واحدة يتم تحديثها باستمرار لتقليل تكلفة القراءة في الخرائط.
- احتفظ بـ `trips` كسجل تاريخي منفصل حتى لا تتضخم وثيقة الموقع.
- في الـ MVP يمكن للسائق استخدام anonymous auth مع كود داخلي، لكن في الإنتاج يفضل أن يتحقق Cloud Function من أكواد السائقين ويصدر Custom Claims مثل `role=driver` أو `role=admin`.
