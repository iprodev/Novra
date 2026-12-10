// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_test/flutter_test.dart';
import 'package:novra/profiles.dart';

void main() {
  test('a profile\'s link fits a QR code that a camera reads off a screen; one too long is said', () {
    // A WARP profile's link is about 700 characters long.
    final warp = 'novra://${'x7_Q-' * 142}';
    final image = qrOf(warp)!;
    expect(image.moduleCount, lessThanOrEqualTo(97));
    // The most a QR code holds is 2953 bytes.
    expect(qrOf('novra://${'x' * 2945}'), isNotNull);
    expect(qrOf('novra://${'x' * 2946}'), isNull);
  });
}
