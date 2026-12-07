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

**مرحله‌های M1 و M2 — تونل DNS، مجموعه‌ی resolverها، اسکنر، resolverهای رمزشده،
ترافیکی که سخت‌تر تشخیص داده می‌شود، و UDP.** کلاینت و سرور، اتصال‌های TCP را از طریق کوئری‌های DNS که از resolverهای
معمولی عبور می‌کنند تونل می‌کنند. داده با Noise رمز می‌شود و KCP تحویل مطمئن آن را
تضمین می‌کند. به resolverها می‌شود از راه UDP، TCP، DNS over TLS یا DNS over HTTPS
وصل شد؛ دو مورد آخر با handshake یک مرورگر. کوئری‌ها بین مجموعه‌ای از resolverها پخش می‌شوند که بر اساس سرعت و افت
امتیاز می‌گیرند، و resolverهای از کار افتاده خودکار کنار گذاشته می‌شوند؛
`novra scan` هم resolverهای کارا را پیدا می‌کند. کلاینت یک پراکسی SOCKS5 برای TCP و
UDP در اختیار برنامه‌ها می‌گذارد که با رمز می‌شود آن را با دستگاه‌های دیگر شریک شد. Novra قالب سیم dnstt را هم پشتیبانی می‌کند و در هر دو جهت با
کلاینت و سرور اصلی dnstt کار می‌کند.

**مرحله‌ی M3 — خروج از Cloudflare WARP.** دستور `novra warp register` یک دستگاه
Cloudflare WARP می‌سازد و لینکی می‌دهد که از WARP خارج می‌شود؛ مستقیم، یا روی یک
تونل DNS. در این حالت آدرسی که دنیا می‌بیند مال Cloudflare است و سرور تونل فقط
یک تونل رمزشده می‌بیند. یک لینک و یک دستگاه از سه راه به WARP می‌رسد که به نوبت
امتحان می‌شوند: WireGuard، بعد MASQUE (یعنی HTTP/3 روی UDP 443) که پروتکل
کلاینت‌های جدید WARP است، و بعد MASQUE روی HTTP/2 (روی TCP 443) که کند است ولی
جایی که UDP رد نمی‌شود رد می‌شود. همه با جایگزین‌هایی که از روی دانسته‌ها درباره‌ی
WARP ساخته شده‌اند تست می‌شوند؛ WireGuard و MASQUE روی HTTP/3 به خود Cloudflare هم
وصل شده‌اند و بقیه هنوز آن‌جا اجرا نشده‌اند. این‌که چه چیزی کجا اجرا شده در
[دانسته‌ها درباره‌ی WARP](docs/protocols/warp.md) آمده است.

**مرحله‌ی M4 — موتور به شکل سرویس** (در حال انجام). `novrad` پروفایل‌ها را نگه
می‌دارد، یکی را وصل می‌کند و وصل نگهش می‌دارد: بررسی می‌کند که تونل واقعاً
ترافیک می‌برد، می‌فهمد کی دیگر نمی‌برد، و دوباره وصل می‌شود. یادش می‌ماند کدام
راهِ یک پروفایل در کدام شبکه وصل شد و دفعه‌ی بعد اول همان را امتحان می‌کند.
`novra` به آن می‌گوید چه کند. بعدی: مسیریابی با bypass داخلی و بعد حالت TUN.
[نقشه‌ی راه](docs/ARCHITECTURE.md#19-roadmap) را ببینید.

## دانلود

هر نسخه در [صفحه‌ی Releases](https://github.com/iprodev/Novra/releases) فایل‌های
اجرایی آماده برای لینوکس (از جمله روترهای MIPS)، ویندوز، macOS و اندروید دارد و
hash‌های SHA-256 آن‌ها در `sha256sums.txt` است. روی گوشی، فایل اندروید در
[Termux](https://termux.dev) اجرا می‌شود:

</div>

```sh
curl -LO https://github.com/iprodev/Novra/releases/latest/download/novra-android-arm64
chmod +x novra-android-arm64
./novra-android-arm64 connect 'novra://…'
```

<div dir="rtl">

روی سرور لینوکس ۶۴ بیتی، `novra-server-linux-amd64` (یا `-arm64`) را بردارید.

## شروع سریع

**سرور** (یک VPS بیرون از شبکه‌ی سانسورشده). یک رکورد `NS` برای zone تونل، مثلاً
`t.example.com`، بسازید که به نامی اشاره کند که به IP سرور می‌رسد. پورت 53 را برای
UDP و TCP باز کنید و بعد:

</div>

```sh
novra-server keygen -key server.key
novra-server run -zone t.example.com -key server.key
```

<div dir="rtl">

برای کلاینت‌ها لینک بسازید و resolverهایی را که باید استفاده کنند بنویسید:

</div>

```sh
novra-server link -zone t.example.com -key server.key -resolver 8.8.8.8 -resolver 1.1.1.1
```

<div dir="rtl">

به هر resolver از چهار راه می‌شود وصل شد. می‌توانید آن‌ها را با هم بدهید؛ کلاینت
از هر کدام که بهتر جواب بدهد بیشتر استفاده می‌کند:

| resolver                                  | راه اتصال                  |
|-------------------------------------------|----------------------------|
| `192.0.2.1`                               | UDP                        |
| `tcp://192.0.2.1`                         | TCP                        |
| `tls://192.0.2.1`                         | DNS over TLS               |
| `tls://dns.example#192.0.2.1`             | DNS over TLS با نام        |
| `https://192.0.2.1/dns-query`             | DNS over HTTPS             |
| `https://dns.example/dns-query#192.0.2.1` | DNS over HTTPS با نام      |

اگر resolver را با نام می‌دهید، IP آن را هم بعد از `#` بنویسید: Novra هیچ‌وقت نام
resolver را از سیستم نمی‌پرسد، چون جواب ممکن است جعلی باشد.

**کمتر شبیه تونل بودن.** موقع ساختن لینک `-stealth` را اضافه کنید تا نام کوئری‌های
کلاینت حدود نصف شود و labelها طول ثابت نداشته باشند. دانلود تقریباً فرقی نمی‌کند؛
آپلود چند برابر کندتر می‌شود. با `-record aaaa` جواب‌ها به‌جای رکورد متنی به شکل
آدرس IPv6 می‌آیند؛ این از resolverهایی که TXT را می‌بندند یا محدود می‌کنند رد
می‌شود، با حدود نصف سرعت دانلود. سرور برای هیچ‌کدام تنظیمی نمی‌خواهد. چیزهای بیشتری را
می‌شود در خود پروفایل تنظیم کرد (`novra link decode`، ویرایش، `novra link encode`):
اینکه resolverهای TLS و HTTPS، handshake کدام مرورگر را ببینند (`fingerprint`،
پیش‌فرض Chrome)، سقف تعداد کوئری در ثانیه به هر resolver (`rate_limit`)، و
lookupهای معمولی که در فاصله‌های تصادفی لابه‌لای ترافیک فرستاده می‌شوند (`cover`).
[معماری](docs/ARCHITECTURE.md#62-dns) را ببینید.

**کلاینت.** با لینک وصل شوید و برنامه‌ها را روی پراکسی SOCKS5 در
`127.0.0.1:1080` تنظیم کنید:

</div>

```sh
novra connect 'novra://…'
```

<div dir="rtl">

برای شریک شدن تونل با دستگاه‌های دیگر شبکه، مثلاً لپ‌تاپی که به hotspot گوشی وصل
است، روی یک آدرس شبکه گوش بدهید و رمز بگذارید:

</div>

```sh
novra connect -listen 0.0.0.0:1080 -auth USER:PASSWORD 'novra://…'
```

<div dir="rtl">

برای استفاده از یک سرور dnstt موجود که به یک پراکسی SOCKS5 وصل است، لینک را با
`-protocol dnstt -exit socks5 -pubkey <کلید عمومی آن سرور>` بسازید.

**خروج از Cloudflare WARP.** یک بار دستگاه ثبت کنید و لینکی را که چاپ می‌شود نگه
دارید. این لینک کلیدهای دستگاه را دارد و فقط مال شماست:

</div>

```sh
novra warp register                      # WARP مستقیم از همین شبکه
novra warp register -masque              # همان، ولی اول MASQUE و بعد WireGuard
novra warp register -over 'novra://…'    # WARP روی یک تونل DNS
novra connect 'novra://…لینک تازه…'
```

<div dir="rtl">

لینک با یک دستگاه از سه راه به WARP می‌رسد: WireGuard، ‏MASQUE و MASQUE روی
HTTP/2؛ و `novra connect` به همین ترتیب امتحانشان می‌کند تا یکی وصل شود. این سه
روی شبکه شکل متفاوتی دارند (WireGuard روی پورت‌های UDP خودش، MASQUE به شکل QUIC
روی UDP 443 و MASQUE روی HTTP/2 به شکل TLS روی TCP 443)؛ پس جایی که یکی بسته است
شاید دیگری رد شود. Cloudflare هر دستگاه را در هر لحظه فقط با یک کلید می‌شناسد،
کلید WireGuard یا کلید MASQUE؛ رفتن از یکی به دیگری یک درخواست به API خود WARP است
که Novra هر وقت لازم شد خودش می‌فرستد. اگر لینکی وصل نشد، `novra connect -v`
می‌گوید endpoint چه کرده است.

در شبکه‌ای که تونل اولِ لینک هیچ‌وقت وصل نمی‌شود، هر بار باید صبر کنید تا آن
شکست بخورد. تونلی را که کار می‌کند جلو بیندازید:

</div>

```sh
novra warp prefer masque 'novra://…لینک WARP شما…'      # یا wireguard یا masque-h2
```

<div dir="rtl">

اگر endpoint داخل لینک بسته باشد، `novra warp scan` آن‌هایی را که جواب می‌دهند
پیدا می‌کند و با `-set` لینک را دوباره با سریع‌ترینشان چاپ می‌کند. اسکن برای
تونلی است که لینک اول امتحان می‌کند؛ با `-wireguard` یا `-masque` می‌شود دیگری
را خواست:

</div>

```sh
novra warp scan -set 'novra://…لینک WARP شما…'
```

<div dir="rtl">

**پیدا کردن resolverهای کارا.** resolverهای پیشنهادی را در یک فایل بنویسید، در هر
خط یک یا چند مورد (هر کدام از شکل‌های بالا، یا بازه‌ی CIDR مثل `192.0.2.0/24` و
`tcp://192.0.2.0/24`)، و بگذارید `novra scan` آن‌ها را با سرور شما امتحان کند. با `-top`، لینک شما را دوباره با سریع‌ترین‌ها چاپ می‌کند:

</div>

```sh
novra scan -link 'novra://…' -top 10 resolvers.txt
```

<div dir="rtl">

**نگه داشتن پروفایل، و اجرا به شکل سرویس.** لینک را می‌شود با یک نام نگه داشت و
با همان نام وصل شد:

</div>

```sh
novra profile add 'novra://…'       # نامی را که گرفت چاپ می‌کند، مثلاً warp
novra connect warp                  # در همین ترمینال، تا وقتی متوقف شود
```

<div dir="rtl">

یا بگذارید `novrad` اتصال را نگه دارد و از هر جا به آن بگویید چه کند:

</div>

```sh
novrad &                            # موتور؛ با بسته شدن ترمینال می‌ماند
novra up warp                       # وصل کن و صبر کن تا وصل شود
novra status
novra log                           # ببین چه می‌کند
novra down
novra settings set connect_on_start warp   # با شروع novrad وصل شو
```

<div dir="rtl">

در هر دو حالت اتصال زیر نظر است: وقتی تونل دیگر ترافیک نبرد دوباره ساخته
می‌شود، و راهی که وصل شد دفعه‌ی بعد در همان شبکه اول امتحان می‌شود. `novra
settings` نشان می‌دهد چه چیزهایی قابل تنظیم است.

## مستندات

- [معماری](docs/ARCHITECTURE.md): Novra چطور ساخته می‌شود و چرا.
- [API کنترل](docs/control-api.md): یک برنامه چطور `novrad` را هدایت می‌کند.
- [دانسته‌ها درباره‌ی WARP](docs/protocols/warp.md).

## ساخت

به Go نیاز دارد (نسخه در [`go.mod`](go.mod)). به هیچ ابزار C نیازی نیست.

</div>

```sh
make            # checks, tests, and a build into ./bin
make race       # tests with the race detector
make fuzz       # fuzz the link, DNS and resolver-address parsers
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
