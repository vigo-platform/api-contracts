# نمونه‌های تست Storage Service

> برای اجرا در **Bruno** یا **Postman**. همه نمونه‌ها با کد واقعی سرویس تطبیق داده شده‌اند.
> شناسه‌ها نمونه‌اند؛ بعد از هر آپلود، `asset_id` واقعی را از پاسخ بردار و در درخواست بعدی بگذار.

---

## ۰. پیش‌نیازها

| مورد | مقدار |
|---|---|
| آدرس مستقیم سرویس | `http://localhost:8082` |
| آدرس از طریق گیت‌وی | `http://localhost:8080` |
| نوع احراز هویت | `Bearer <access token>` |
| هدر لازم | `Authorization: Bearer …` |
| توکن | از Auth بگیر؛ نقش باید ATHLETE / COACH / ADMIN باشد |

**متغیرهای محیطی پیشنهادی:**

```text
base_url      = http://localhost:8082
coach_token   = <توکن مربی>
athlete_token = <توکن ورزشکار>
admin_token   = <توکن مدیر>
coach_id      = <UUID مربی>
athlete_id    = <UUID ورزشکار>
```

> در Bruno این‌ها را در `environments/Local.bru` بگذار و توکن‌ها را در فایل محلیِ untracked نگه دار.

---

## ۱. آپلود فایل عمومی (تصویر پروفایل)

**درخواست**

```http
POST {{base_url}}/api/v1/assets/public
Authorization: Bearer {{coach_token}}
Content-Type: multipart/form-data
```

| فیلد | نوع | مقدار نمونه |
|---|---|---|
| `file` | فایل | `avatar.png` (کمتر از ۲۰ مگابایت) |

**پاسخ موفق `201`**

```json
{
  "success": true,
  "code": "CREATED",
  "message": "File uploaded",
  "message_fa": "فایل بارگذاری شد",
  "data": {
    "asset_id": "7d1c0b1e-0000-4000-8000-000000000001",
    "owner_user_id": "d489391f-73e9-4545-ac65-7dd2552c1a9a",
    "original_filename": "avatar.png",
    "content_type": "image/png",
    "size_bytes": 48213,
    "visibility": "PUBLIC",
    "status": "ACTIVE",
    "public_url": "/api/v1/assets/7d1c0b1e-0000-4000-8000-000000000001/content",
    "created_at": "2026-11-21T09:00:00Z",
    "updated_at": "2026-11-21T09:00:00Z"
  },
  "timestamp": "2026-11-21T09:00:00Z"
}
```

**چه چیزی را بررسی کن:**
- `visibility` باید `PUBLIC` باشد.
- `public_url` باید پر باشد.
- `size_bytes` باید با حجم واقعی فایل بخواند.

---

## ۲. آپلود فایل خصوصی (مدرک مربی)

**درخواست**

```http
POST {{base_url}}/api/v1/assets/private
Authorization: Bearer {{coach_token}}
Content-Type: multipart/form-data
```

| فیلد | نوع | مقدار نمونه |
|---|---|---|
| `file` | فایل | `certificate.pdf` |

**پاسخ موفق `201`**

```json
{
  "success": true,
  "code": "CREATED",
  "message": "File uploaded",
  "message_fa": "فایل بارگذاری شد",
  "data": {
    "asset_id": "7d1c0b1e-0000-4000-8000-000000000002",
    "owner_user_id": "d489391f-73e9-4545-ac65-7dd2552c1a9a",
    "original_filename": "certificate.pdf",
    "content_type": "application/pdf",
    "size_bytes": 154320,
    "visibility": "PRIVATE",
    "status": "ACTIVE",
    "public_url": null,
    "created_at": "2026-11-21T09:01:00Z",
    "updated_at": "2026-11-21T09:01:00Z"
  },
  "timestamp": "2026-11-21T09:01:00Z"
}
```

**چه چیزی را بررسی کن:**
- `visibility` باید `PRIVATE` باشد.
- `public_url` باید `null` باشد. **اگر پر بود، باگ امنیتی است.**

---

## ۳. بررسی محتوای فایل عمومی بدون توکن

**درخواست**

```http
GET {{base_url}}/api/v1/assets/<asset_id_public>/content
```

بدون هدر Authorization.

**پاسخ موفق `200`** — بایت خام با هدرهای:

```text
Content-Type: image/png
Content-Length: 48213
X-Content-Type-Options: nosniff
Content-Disposition: inline; filename="avatar.png"
```

---

## ۴. تلاش برای خواندن فایل خصوصی بدون توکن (تست امنیتی)

**درخواست**

```http
GET {{base_url}}/api/v1/assets/<asset_id_private>/content
```

بدون هدر Authorization.

**پاسخ مورد انتظار `404`**

```json
{
  "success": false,
  "code": "NOT_FOUND",
  "message": "File or version not found",
  "message_fa": "فایل یا نسخه یافت نشد",
  "data": null,
  "timestamp": "2026-11-21T09:02:00Z"
}
```

**چرا `404` و نه `403`؟** تا کسی نتواند با تفاوت کد وضعیت بفهمد فایل خصوصی وجود دارد یا نه. این عمدی است و در ارائه ارزش گفتن دارد.

---

## ۵. گرفتن لینک موقت دانلود فایل خصوصی

**درخواست**

```http
GET {{base_url}}/api/v1/assets/<asset_id_private>/download-url
Authorization: Bearer {{coach_token}}
```

**پاسخ موفق `200` — با بک‌اند S3:**

```json
{
  "success": true,
  "code": "OK",
  "message": "Request completed",
  "message_fa": "درخواست انجام شد",
  "data": {
    "url": "https://<account>.parspack.net/<bucket>/private/<key>?X-Amz-Signature=...",
    "mode": "PRESIGNED",
    "expires_at": "2026-11-21T09:12:00Z"
  },
  "timestamp": "2026-11-21T09:02:00Z"
}
```

**پاسخ موفق `200` — با بک‌اند فایل‌سیستم:**

```json
{
  "success": true,
  "code": "OK",
  "message": "Request completed",
  "message_fa": "درخواست انجام شد",
  "data": {
    "url": "/api/v1/assets/7d1c0b1e-0000-4000-8000-000000000002/content",
    "mode": "STREAM",
    "expires_at": "2026-11-21T09:12:00Z"
  },
  "timestamp": "2026-11-21T09:02:00Z"
}
```

**چه چیزی را بررسی کن:**
- `mode` مطابق بک‌اند باشد: `PRESIGNED` برای S3، `STREAM` برای فایل‌سیستم.
- `expires_at` حدود ۱۰ دقیقه بعد باشد.
- با توکن یک کاربر بیگانه، پاسخ باید `403` باشد.

---

## ۶. اعطای دسترسی به یک کاربر دیگر

**درخواست**

```http
POST {{base_url}}/api/v1/assets/<asset_id_private>/access
Authorization: Bearer {{coach_token}}
Content-Type: application/json

{
  "user_id": "9c279da3-4441-4cc3-aa46-f6fbe3293b45",
  "permission": "READ"
}
```

**پاسخ موفق `200`**

```json
{
  "success": true,
  "code": "OK",
  "message": "Request completed",
  "message_fa": "درخواست انجام شد",
  "data": {
    "asset_id": "7d1c0b1e-0000-4000-8000-000000000002",
    "granted": "9c279da3-4441-4cc3-aa46-f6fbe3293b45",
    "permission": "READ"
  },
  "timestamp": "2026-11-21T09:03:00Z"
}
```

**تست منفی:** همان درخواست را با توکن یک کاربر غیرمالک بفرست → `403`.

---

## ۷. مشاهده فهرست دسترسی‌ها

```http
GET {{base_url}}/api/v1/assets/<asset_id_private>/access
Authorization: Bearer {{coach_token}}
```

**پاسخ `200`**

```json
{
  "success": true,
  "code": "OK",
  "message": "Request completed",
  "message_fa": "درخواست انجام شد",
  "data": [
    {
      "user_id": "9c279da3-4441-4cc3-aa46-f6fbe3293b45",
      "permission": "READ",
      "created_at": "2026-11-21T09:03:00Z"
    }
  ],
  "timestamp": "2026-11-21T09:04:00Z"
}
```

---

## ۸. لغو دسترسی

```http
DELETE {{base_url}}/api/v1/assets/<asset_id_private>/access/<user_id>
Authorization: Bearer {{coach_token}}
```

**پاسخ `200`**

```json
{
  "success": true,
  "code": "DELETED",
  "message": "File deleted",
  "message_fa": "فایل حذف شد",
  "data": null,
  "timestamp": "2026-11-21T09:05:00Z"
}
```

> کد `DELETED` بین «حذف فایل» و «لغو دسترسی» مشترک است؛ ملاک درست بودن، کد و وضعیت است نه متن پیام.

**تست بعدی:** همان کاربر حالا با `/content` باید `403` بگیرد.

---

## ۹. آپلود فایل برنامه برای ورزشکار (COACH)

**درخواست**

```http
POST {{base_url}}/api/v1/files
Authorization: Bearer {{coach_token}}
Content-Type: multipart/form-data
```

| فیلد | نوع | مقدار نمونه |
|---|---|---|
| `file` | فایل | `plan.pdf` |
| `athlete_id` | متن | `9c279da3-4441-4cc3-aa46-f6fbe3293b45` |
| `category` | متن | `WORKOUT` |
| `title` | متن | `Weekly workout` |
| `description` | متن (اختیاری) | `Phase 1` |

**پاسخ موفق `201`**

```json
{
  "success": true,
  "code": "CREATED",
  "message": "File uploaded",
  "message_fa": "فایل بارگذاری شد",
  "data": {
    "file_id": "3a6a1d2c-0000-4000-8000-000000000010",
    "coach_id": "d489391f-73e9-4545-ac65-7dd2552c1a9a",
    "athlete_id": "9c279da3-4441-4cc3-aa46-f6fbe3293b45",
    "category": "WORKOUT",
    "title": "Weekly workout",
    "description": "Phase 1",
    "latest_version": 1,
    "content_type": "application/pdf",
    "size_bytes": 23110,
    "created_at": "2026-11-21T09:06:00Z",
    "updated_at": "2026-11-21T09:06:00Z"
  },
  "timestamp": "2026-11-21T09:06:00Z"
}
```

**حالت‌های خطا که ارزش تست دارند:**

| سناریو | انتظار |
|---|---|
| بدون رابطه فعال با ورزشکار | `403 NO_ACTIVE_RELATION` |
| آپلود برای خودِ مربی (`athlete_id` = خودش) | `403 FORBIDDEN` |
| عنوان تکراری برای همان ورزشکار و دسته | `409 FILE_ALREADY_EXISTS` |
| فایل ۲۵ مگابایتی | `413 FILE_TOO_LARGE` |
| فایل `.exe` | `415 UNSUPPORTED_MEDIA_TYPE` |
| فایل PNG با پسوند PDF | `400 FILE_CONTENT_MISMATCH` |

---

## ۱۰. افزودن نسخه جدید

```http
POST {{base_url}}/api/v1/files/<file_id>/versions
Authorization: Bearer {{coach_token}}
Content-Type: multipart/form-data
```

| فیلد | مقدار |
|---|---|
| `file` | `plan-v2.pdf` |
| `change_note` | `Added week 4` |

**پاسخ `201`**

```json
{
  "success": true,
  "code": "CREATED",
  "message": "File uploaded",
  "message_fa": "فایل بارگذاری شد",
  "data": {
    "version": 2,
    "original_name": "plan-v2.pdf",
    "content_type": "application/pdf",
    "size_bytes": 24980,
    "checksum_sha256": "…64 hex characters…",
    "change_note": "Added week 4",
    "uploaded_by": "d489391f-73e9-4545-ac65-7dd2552c1a9a",
    "uploaded_at": "2026-11-21T09:07:00Z"
  },
  "timestamp": "2026-11-21T09:07:00Z"
}
```

**بررسی:** `version` باید ۲ باشد و در دریافت جزئیات، هر دو نسخه دیده شوند.

---

## ۱۱. دریافت متادیتا و تاریخچه نسخه‌ها

```http
GET {{base_url}}/api/v1/files/<file_id>
Authorization: Bearer {{coach_token}}
```

**پاسخ `200`** — شیء `FileMetadata` به‌همراه آرایهٔ `versions` از جدید به قدیم.

---

## ۱۲. دانلود فایل

```http
GET {{base_url}}/api/v1/files/<file_id>/download
Authorization: Bearer {{athlete_token}}
```

**پاسخ `200`** — بایت خام با هدرها:

```text
Content-Type: application/pdf
Content-Length: 24980
X-File-Version: 2
X-Content-Type-Options: nosniff
Cache-Control: no-store
Content-Disposition: attachment; filename*=UTF-8''plan-v2.pdf
```

**دانلود نسخهٔ مشخص:**

```http
GET {{base_url}}/api/v1/files/<file_id>/download?version=1
```

---

## ۱۳. ویرایش متادیتا

```http
PATCH {{base_url}}/api/v1/files/<file_id>
Authorization: Bearer {{coach_token}}
Content-Type: application/json

{
  "title": "Weekly workout – revised",
  "description": "Updated after review"
}
```

**پاسخ `200`** با متادیتای جدید. `latest_version` نباید تغییر کند، چون نسخهٔ جدید ساخته نشده.

---

## ۱۴. حذف نرم

```http
DELETE {{base_url}}/api/v1/files/<file_id>
Authorization: Bearer {{coach_token}}
```

**پاسخ `200`**

```json
{
  "success": true,
  "code": "DELETED",
  "message": "File deleted",
  "message_fa": "فایل حذف شد",
  "data": null,
  "timestamp": "2026-11-21T09:08:00Z"
}
```

**پس از حذف:** همان `GET /files/<file_id>` باید `404` بدهد و فایل از لیست حذف شود. بایت‌ها برای audit باقی می‌مانند.

---

## ۱۵. فهرست فایل‌ها با نقش‌های مختلف

```http
GET {{base_url}}/api/v1/files?page=0&size=20
Authorization: Bearer <token>
```

| توکن | چه می‌بیند |
|---|---|
| ATHLETE | فقط فایل‌هایی که به او خطاب شده |
| COACH | فقط فایل‌هایی که خودش آپلود کرده |
| ADMIN | همهٔ فایل‌های حذف‌نشده |

**تست نفوذ:** ATHLETE با `athlete_id` شخص دیگر → `403`.

---

## ۱۶. چک سلامت

```http
GET {{base_url}}/actuator/health
```

```json
{ "status": "UP" }
```

---

# چک‌لیست ارائه

برای اینکه در ارائه «همه‌چیز کار می‌کند» نشان داده شود، این ترتیب را اجرا کن:

| # | سناریو | چیزی که ثابت می‌کند |
|---|---|---|
| ۱ | آپلود عمومی → دریافت `public_url` → باز کردن بدون توکن | فایل عمومی درست سرو می‌شود |
| ۲ | آپلود خصوصی → `public_url` برابر null | فایل خصوصی آدرس دائمی ندارد |
| ۳ | درخواست بدون توکن به فایل خصوصی → `404` | فایل خصوصی لو نمی‌رود |
| ۴ | دریافت لینک موقت → باز شدن لینک | presigned درست کار می‌کند |
| ۵ | اعطا → دسترسی، لغو → `403` | کنترل دسترسی واقعی است |
| ۶ | آپلود فایل برنامه → نسخه جدید → دانلود نسخه ۱ و ۲ | نسخه‌بندی درست است |
| ۷ | آپلود با پسوند جعلی → `400` | اعتبارسنجی بر محتوا است نه نام |
| ۸ | حذف → `404` در دریافت | حذف نرم درست است |

> اگر مورد ۲ یا ۳ نتیجهٔ دیگری داد، آن را نشان نده و به من بگو؛ یعنی باگ واقعی برگشته است.
