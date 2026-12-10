// SPDX-License-Identifier: AGPL-3.0-or-later

/// A day of the Solar Hijri calendar, Iran's: year, month (1 to 12) and
/// day.
typedef JalaliDate = ({int year, int month, int day});

/// The Solar Hijri date of a Gregorian one, by the arithmetic rule in
/// common use, which agrees with the calendar for every year from 1178 to
/// 1633 (1799 to 2254 in the Gregorian).
JalaliDate toJalali(int gy, int gm, int gd) {
  const gdm = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334];
  var jy = gy <= 1600 ? 0 : 979;
  gy -= gy <= 1600 ? 621 : 1600;
  final gy2 = gm > 2 ? gy + 1 : gy;
  var days = 365 * gy + (gy2 + 3) ~/ 4 - (gy2 + 99) ~/ 100 + (gy2 + 399) ~/ 400 - 80 + gd + gdm[gm - 1];
  jy += 33 * (days ~/ 12053);
  days %= 12053;
  jy += 4 * (days ~/ 1461);
  days %= 1461;
  if (days > 365) {
    jy += (days - 1) ~/ 365;
    days = (days - 1) % 365;
  }
  final jm = days < 186 ? 1 + days ~/ 31 : 7 + (days - 186) ~/ 30;
  final jd = 1 + (days < 186 ? days % 31 : (days - 186) % 30);
  return (year: jy, month: jm, day: jd);
}

/// The months of the Solar Hijri calendar, in Persian.
const jalaliMonths = [
  'فروردین', 'اردیبهشت', 'خرداد', 'تیر', 'مرداد', 'شهریور', //
  'مهر', 'آبان', 'آذر', 'دی', 'بهمن', 'اسفند',
];
