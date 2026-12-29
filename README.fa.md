<div dir="rtl">

# Novra

[English](README.md) · **فارسی**

Novra شما را از شبکه‌های به‌شدت سانسورشده به اینترنت آزاد می‌رساند؛ حتی در زمان
قطعی، وقتی تنها چیزی که هنوز از کشور خارج می‌شود DNS از طریق resolverهای داخلی است.

Novra یک موتور است که چند لایه‌ی مشخص را به هر ترتیبی که شبکه اجازه بدهد روی هم
می‌چیند، خودش یک مسیر کارا پیدا می‌کند، و در طرف مقابل فقط به یک فایل اجرایی
سرور نیاز دارد.

Novra سه مخزن است:

| مخزن | چیست |
|------|------|
| **Novra** (همین) | اپ، برای اندروید و لینوکس |
| [NovraCore](https://github.com/iprodev/NovraCore) | موتور، کلاینت خط فرمان `novra` و سرویس آن `novrad` |
| [NovraServer](https://github.com/iprodev/NovraServer) | `novra-server`، برنامه‌ای که گرداننده‌ی سرور اجرا می‌کند |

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

## اپ اندروید

اپ همان موتور است با یک صفحه، به فارسی، انگلیسی، چینی، روسی، ترکی، عربی و کوردی سورانی: یک دکمه
برای وصل شدن و صفحه‌ای که می‌گوید وصل است یا نه، با آنچه سرور از باقی‌مانده‌ی حساب
می‌گوید (راهی که به آن وصل است، جایی که تونل از آن بیرون می‌آید با نشانی و شبکه و
مکانش، و آنچه رد و بدل شده در «جزئیات» است)، پروفایل از روی لینک، نشانی اشتراک (صفحه‌ی
هر مشتری در پنل، که خودش از داخل تونل، هر چند وقت که شما یا پنل بگویید، دوباره گرفته
می‌شود؛ هر اشتراک گروهی جدا با نام و آیکون خودش، باقی‌مانده‌ی حساب و تا کی، و تنظیمات خودش) یا کد QR (با دوربین، از روی عکس، یا عکسی که از برنامه‌ی دیگری
فرستاده شود) یا ساختن پروفایل WARP داخل خود اپ، پیدا کردن و نگه داشتن سریع‌ترین راه
سرور وقتی وصل است (و امتحان آن پیش از بقیه در دفعه‌ی بعد)، رفتن به DNS فقط وقتی هیچ راه
دیگری کار نمی‌کند، شروع راه CDN پشت نام یک سایت شناخته‌شده جایی که شبکه آن را از روی نام
خودش قطع می‌کند، چیدن راه‌ها به ترتیب دلخواه،
یافتن ریزالور از همان شبکه‌ی خودت برای تونل DNS، ریزالورهای خودت برای همه‌ی تونل‌های
DNS، پرسیدن از هر ریزالور با رکورد TXT یا AAAA یا A، هر کدام که رد شود، و دیدن وضعیت
هر ریزالور، یک مسیریابی
به شکل فهرستی از قانون‌ها که با چند لمس ساخته می‌شوند (یک سایت، یک کشور، فهرستی آماده
مثل تبلیغات یا تلگرام، نشانی‌ها، تورنت؛ از تونل، مستقیم، مسدود یا از سروری دیگر) یا به
شکل JSON، با آزمودن این‌که هر سایت از کجا می‌رود و آوردن مسیریابی پیکربندی v2rayNG یا
Xray، ظاهر روشن و تیره، سنجش سرعت از داخل تونل و، برای WARP، گشتن دنبال راه سریع‌تر
وقتی وصل است، اتصالی که با بریده شدن راه زیرش یا عوض شدن شبکه‌ی گوشی قطع نمی‌شود (با
سرور Novra، که می‌تواند آن را روی راه دومی که آماده نگه داشته می‌شود، یا روی چند راه
هم‌زمان هم ببرد)، پینگ هر سرور، مرتب کردن بر اساس آن و حذف سرورهای بی‌پاسخ، نگه داشتن
تونل هنگام عوض کردن سرور، اشتراک‌گذاری تونل با دستگاه‌های همان وای‌فای یا هات‌اسپات
(SOCKS5 و HTTP، با رمز)، پشتیبان سرورها و تنظیمات در یک فایل، DNS داخل تونل و در صورت
تمایل فقط IPv4، بررسی نسخه‌ی تازه‌تر، و یک کاشی در تنظیمات سریع. خبرها و راهنمایی در
تلگرام است: [t.me/NovraApp](https://t.me/NovraApp) و
[t.me/NovraSupport](https://t.me/NovraSupport). اپ یک VPN است: کل گوشی از تونل
می‌رود، یا فقط برنامه‌هایی که انتخاب می‌کنی، یا همه به‌جز آن‌ها؛ بدون root و
بدون Termux.

فایل
[`Novra-arm64-v8a.apk`](https://github.com/iprodev/Novra/releases/latest/download/Novra-arm64-v8a.apk)
را از آخرین نسخه بگیر و باز کن؛ اندروید یک بار می‌پرسد مرورگرت اجازه‌ی نصب اپ
دارد یا نه. داخل اپ یک لینک `novra://` یا نشانی اشتراکی را که گرفته‌ای بچسبان، کد QR آن را اسکن کن یا یک WARP
رایگان بساز و وصل شو.
گوشی‌های قدیمی ۳۲ بیتی `Novra-armeabi-v7a.apk` را می‌خواهند. هر نسخه با کلید
خود پروژه امضا می‌شود؛ [Novra برای اندروید](docs/android.md#signing) می‌گوید چطور
یک APK را بررسی کنی.

<p>
  <img src="docs/img/app-home.png" width="200" alt="">
  <img src="docs/img/app-servers.png" width="200" alt="">
  <img src="docs/img/app-routing.png" width="200" alt="">
  <img src="docs/img/app-settings.png" width="200" alt="">
</p>

اپ: وصل؛ سرورها؛ مسیریابی؛ تنظیمات.

## Novra برای لینوکس

همین اپ روی کامپیوتر لینوکسی، با موتوری که سرویسِ خود سیستم است: کل کامپیوتر از
تونل می‌رود. فایل
[`novra-linux-amd64.deb`](https://github.com/iprodev/Novra/releases/latest/download/novra-linux-amd64.deb)
یا [`.rpm`](https://github.com/iprodev/Novra/releases/latest/download/novra-linux-amd64.rpm)
را (برای کامپیوترهای ARM شصت‌وچهار بیتی `arm64`) از آخرین نسخه بگیر؛ برای اوبونتو
۲۲.۰۴، دبیان ۱۲، فدورا ۳۶ یا بعدتر:

</div>

```sh
sudo apt install ./novra-linux-amd64.deb       # or: sudo dnf install ./novra-linux-amd64.rpm
```

<div dir="rtl">

و Novra را از فهرست برنامه‌ها باز کن. هر کس نصبش کند می‌تواند از آن استفاده کند؛
[Novra برای لینوکس](docs/linux.md) می‌گوید کاربرهای دیگر را چطور راه بدهی و اپ
چطور کنار هم گذاشته شده.

## خط فرمان، و سرور خودتان

همین موتور یک خط فرمان هم دارد که در Termux و روی روترها هم اجرا می‌شود:
[NovraCore](https://github.com/iprodev/NovraCore/blob/main/README.fa.md) برنامه‌ها را دارد و می‌گوید چه کارهایی
می‌کنند: تونل DNS، خروج از Cloudflare WARP، اسکن برای resolverها و endpointهای
کارا، قاعده‌های مسیریابی، و tunnel device برای کل سیستم.

تونل DNS یک سرور بیرون از شبکه‌ی سانسورشده می‌خواهد:
[NovraServer](https://github.com/iprodev/NovraServer/blob/main/README.fa.md) می‌گوید چطور اجرایش کنید و لینک‌های
`novra://` را که کاربرانش در اپ می‌چسبانند چطور بسازید؛
[NovraPanel](https://github.com/iprodev/NovraPanel/blob/main/README.fa.md) مشتری‌های چند
سرور این‌چنینی را از یک صفحه‌ی وب مدیریت می‌کند. پروفایل WARP سرور نمی‌خواهد؛ اپ
خودش آن را می‌سازد.

## مستندات

- [Novra برای اندروید](docs/android.md): اپ چطور ساخته، build، تست و امضا می‌شود.
- [Novra برای لینوکس](docs/linux.md): اپ روی کامپیوتر، با موتوری که سرویس سیستم است.
- [معماری](https://github.com/iprodev/NovraCore/blob/main/docs/ARCHITECTURE.md): Novra چطور ساخته می‌شود و چرا، و [نقشه‌ی راه](https://github.com/iprodev/NovraCore/blob/main/docs/ARCHITECTURE.md#19-roadmap).
- [دانسته‌ها درباره‌ی WARP](https://github.com/iprodev/NovraCore/blob/main/docs/protocols/warp.md).

## ساخت

اپ به Go، Flutter و Android SDK و NDK نیاز دارد. موتورش هسته است، که به شکل ماژول
Go با نسخه‌ای که [`go.mod`](go.mod) می‌گوید گرفته می‌شود و موقع ساخت اپ برای
اندروید bind می‌شود:

</div>

```sh
scripts/install-flutter.sh          # the Flutter SDK the app is built with; prints its bin directory
make android-check                  # flutter analyze and the app's tests
make android-apk                    # the engine (gomobile) and the APKs
```

<div dir="rtl">

[Novra برای اندروید](docs/android.md) بیشتر می‌گوید. برای لینوکس، `make linux-packages`
فایل‌های `.deb` و `.rpm` را می‌سازد ([Novra برای لینوکس](docs/linux.md#building)).

## پلتفرم‌ها

اندروید، ویندوز، macOS، لینوکس و OpenWrt (از جمله روترهای MIPS). موتور و سرور با
Go نوشته می‌شوند، رابط کاربری با Flutter، و اندروید فقط یک لایه‌ی نازک Kotlin برای
`VpnService` دارد. اپ فعلاً برای اندروید و لینوکس است؛ پلتفرم‌های دیگر خط فرمان را
دارند.

## مجوز

Copyright © 2026 The Novra Authors.

Novra نرم‌افزار آزاد است و تحت [مجوز GNU Affero General Public License نسخه‌ی ۳ یا
بالاتر](LICENSE) منتشر می‌شود. استفاده، بررسی، تغییر و اشتراک آن آزاد است. اگر آن را
منتشر کنید، یا نسخه‌ی تغییریافته‌ای را اجرا کنید که دیگران از طریق شبکه از آن استفاده
می‌کنند (مثلاً یک `novra-server` تغییریافته)، باید کد منبع نسخه‌ی خودتان را با همین
مجوز در اختیار آن‌ها بگذارید.

</div>
