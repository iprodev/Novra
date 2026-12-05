<div dir="rtl">

# Novra

[English](README.md) · **فارسی**

Novra شما را از شبکه‌های به‌شدت سانسورشده به اینترنت آزاد می‌رساند؛ حتی در زمان
قطعی، وقتی تنها چیزی که هنوز از کشور خارج می‌شود DNS از طریق resolverهای داخلی است.

Novra یک موتور است که چند لایه‌ی مشخص را به هر ترتیبی که شبکه اجازه بدهد روی هم
می‌چیند، خودش یک مسیر کارا پیدا می‌کند، و در طرف مقابل فقط به یک فایل اجرایی
سرور نیاز دارد.

</div>

```
your apps
  └─ Novra engine
       └─ exit      WARP (MASQUE / WireGuard), own relay, or direct
          └─ session   Noise + KCP, or QUIC
             └─ wire      DNS queries and answers
                └─ carrier   many resolvers at once, UDP / TCP / DoT / DoH
```

<div dir="rtl">

## وضعیت

**مرحله‌ی M0 — پایه‌ها.** معماری، interfaceهای اصلی، state machine اتصال، ساختار
پروفایل و لینک‌های اشتراک `novra://` همراه با تست و CI آماده است. هنوز هیچ
اتصالی برقرار نمی‌شود؛ [نقشه‌ی راه](docs/ARCHITECTURE.md#19-roadmap) را ببینید.

## مستندات

- [معماری](docs/ARCHITECTURE.md): Novra چطور ساخته می‌شود و چرا.

## ساخت

به Go نیاز دارد (نسخه در [`go.mod`](go.mod)). به هیچ ابزار C نیازی نیست.

</div>

```sh
make            # gofmt check, vet, tests, build into ./bin
make race       # tests with the race detector
make cross      # static binaries for every release target into ./dist
```

<div dir="rtl">

## پلتفرم‌ها

اندروید، ویندوز، macOS، لینوکس و OpenWrt (از جمله روترهای MIPS). موتور و سرور با
Go نوشته می‌شوند، رابط کاربری با Flutter، و اندروید فقط یک لایه‌ی نازک Kotlin برای
`VpnService` دارد.

## مجوز

Copyright © 2026 The Novra Authors.

Novra نرم‌افزار آزاد است و تحت [مجوز GNU Affero General Public License نسخه‌ی ۳ یا
بالاتر](LICENSE) منتشر می‌شود. استفاده، بررسی، تغییر و اشتراک آن آزاد است. اگر آن را
منتشر کنید، یا نسخه‌ی تغییریافته‌ای را اجرا کنید که دیگران از طریق شبکه از آن استفاده
می‌کنند (مثلاً یک `novra-server` تغییریافته)، باید کد منبع نسخه‌ی خودتان را با همین
مجوز در اختیار آن‌ها بگذارید.

</div>
