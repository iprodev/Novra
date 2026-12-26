// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_test/flutter_test.dart';
import 'package:novra/profiles.dart';

void main() {
  test('a profile\'s link fits a QR code that a camera reads off a screen; one too long is said', () {
    // The link of a server with 25 ways, short as the engine gives it, has about 620
    // characters; in the older packing it had 1490, and 129 dots a side.
    final server = 'novra://${'x7_Q-' * 124}';
    expect(qrOf(server)!.moduleCount, lessThanOrEqualTo(85));
    // The most a QR code holds is 2953 bytes.
    expect(qrOf('novra://${'x' * 2945}'), isNotNull);
    expect(qrOf('novra://${'x' * 2946}'), isNull);
  });
}
