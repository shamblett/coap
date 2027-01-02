import 'package:coap/src/option/integer_option.dart';
import 'package:test/test.dart';
import 'package:typed_data/typed_data.dart';

void main() {
  test('Integer options use network byte order without leading zeros', () {
    const cases = {
      0: <int>[],
      255: [0xff],
      256: [1, 0],
      65536: [1, 0, 0],
      65537: [1, 0, 1],
      65792: [1, 1, 0],
      16777216: [1, 0, 0, 0],
      4294967295: [0xff, 0xff, 0xff, 0xff],
    };

    for (final MapEntry(key: value, value: bytes) in cases.entries) {
      expect(MaxAgeOption(value).byteValue, bytes, reason: '$value');
      expect(
        MaxAgeOption.parse(Uint8Buffer()..addAll(bytes)).value,
        value,
        reason: '$bytes',
      );
    }
  });
}
