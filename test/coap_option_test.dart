/*
 * Package : Coap
 * Author : S. Hamblett <steve.hamblett@linux.com>
 * Date   : 09/05/2018
 * Copyright :  S.Hamblett
 */
import 'dart:convert';
import 'package:coap/coap.dart';
import 'package:coap/src/option/coap_option_type.dart';
import 'package:test/test.dart';
import 'package:typed_data/typed_data.dart' as typed;

void main() {
  group('Options', () {
    const encoder = Utf8Encoder();

    test('Raw', () {
      final raw = typed.Uint8Buffer()..addAll(encoder.convert('raw'));
      final opt = Size2Option.parse(raw);
      expect(opt.byteValue, raw);
      expect(opt.type, OptionType.size2);
    });

    test('IntValue', () {
      const oneByteValue = 255;
      const twoByteValue = oneByteValue + 1;
      const fourByteValue = (1 << 32) - 1;
      const fiveByteValue = fourByteValue + 1;
      final opt1 = Size2Option(oneByteValue);
      final opt2 = Size2Option(twoByteValue);
      final opt3 = Size2Option(fourByteValue);
      expect(
        () => Size2Option(fiveByteValue),
        throwsA(isA<UnknownElectiveOptionException>()),
      );
      expect(opt1.length, 1);
      expect(opt2.length, 2);
      expect(opt3.length, 4);
      expect(opt1.value, oneByteValue);
      expect(opt2.value, twoByteValue);
      expect(opt3.value, fourByteValue);
      expect(opt1.type, OptionType.size2);
      expect(opt2.type, OptionType.size2);
      expect(opt3.type, OptionType.size2);
    });

    test('String', () {
      const s = 'hello world';
      final opt = UriHostOption(s);
      expect(opt.length, 11);
      expect(s, opt.value);
      expect(opt.type, OptionType.uriHost);
    });

    test('Name', () {
      final opt = UriQueryOption.parse(typed.Uint8Buffer());
      expect(opt.name, 'Uri-Query');
    });

    test('Value', () {
      final opt = MaxAgeOption(10);
      expect(opt.value, 10);

      final opt1 = UriQueryOption('Hello');
      expect(opt1.value, 'Hello');
    });

    test('Is default', () {
      final opt = MaxAgeOption(OptionType.maxAge.defaultValue! as int);
      expect(opt.isDefault, isTrue);
    });

    test('To string', () {
      final opt = MaxAgeOption(OptionType.maxAge.defaultValue! as int);
      expect(opt.toString(), 'Max-Age: 60');
    });

    test('Option format', () {
      expect(OptionType.maxAge.optionFormat, OptionFormat.integer);
      expect(OptionType.uriHost.optionFormat, OptionFormat.string);
      expect(OptionType.eTag.optionFormat, OptionFormat.opaque);
    });

    test('Equality', () {
      const oneByteValue = 255;
      const twoByteValue = 256;

      final opt1 = ContentFormatOption(oneByteValue);

      final opt2 = ContentFormatOption(twoByteValue);

      final opt3 = ContentFormatOption(twoByteValue);

      expect(opt1 == opt2, isFalse);
      expect(opt2 == opt3, isTrue);
    });

    test('Join', () {
      final opt1 = UriPathOption('Hello');
      final opt2 = UriPathOption('from');
      final opt3 = UriPathOption('me');
      final str = [
        opt1,
        opt2,
        opt3,
      ].map((final option) => option.valueString).join('/');
      expect(str, 'Hello/from/me');
    });

    test('Critical', () {
      expect(OptionType.uriPath.isCritical, true);
    });

    test('Elective', () {
      expect(OptionType.uriPath.isElective, false);
    });

    test('Unsafe', () {
      expect(OptionType.uriHost.isUnsafe, true);
      expect(OptionType.ifMatch.isUnsafe, false);
    });

    test('Safe', () {
      expect(OptionType.uriHost.isSafe, false);
      expect(OptionType.ifMatch.isSafe, true);
    });

    test('OCF Options', () {
      final ocfContentFormatVersion = OcfContentFormatVersion.fromVersion(
        10,
        13,
        2,
      );
      expect(ocfContentFormatVersion.valueString, '10.13.2');

      final ocfAcceptContentFormatVersion =
          OcfAcceptContentFormatVersion.fromVersion(1, 0, 0);
      expect(ocfAcceptContentFormatVersion.valueString, '1.0.0');

      expect(
        // Option only has one byte but two bytes are required.
        () => OcfAcceptContentFormatVersion.fromVersion(0, 0, 1),
        throwsA(const TypeMatcher<UnknownCriticalOptionException>()),
      );
    });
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
          MaxAgeOption.parse(typed.Uint8Buffer()..addAll(bytes)).value,
          value,
          reason: '$bytes',
        );
      }
    });
  });

  group('Block Option', () {
    test('Get value', () {
      /// Helper function that creates a BlockOption with the specified
      /// parameters and serializes them to a byte array.
      typed.Uint8Buffer? toBytes(
        final BlockSize szx,
        final int num, {
        required final bool m,
      }) {
        final opt = Block1Option.fromParts(num, szx, m: m);
        return opt.blockValueBytes;
      }

      // Test assumes network byte ordering is needed
      expect(toBytes(BlockSize.blockSize16, 0, m: false), <int>[]);
      expect(toBytes(BlockSize.blockSize16, 1, m: false), [0x10]);
      expect(toBytes(BlockSize.blockSize16, 15, m: false), [0xf0]);
      expect(toBytes(BlockSize.blockSize16, 16, m: false), [0x01, 0x00]);
      expect(toBytes(BlockSize.blockSize16, 79, m: false), [0x04, 0xf0]);
      expect(toBytes(BlockSize.blockSize16, 113, m: false), [0x07, 0x10]);

      // RFC 7959 allows block numbers of up to 20 bits.
      expect(toBytes(BlockSize.blockSize16, 26387, m: false), [6, 0x71, 0x30]);
      expect(toBytes(BlockSize.blockSize16, 1048575, m: false), [
        0xff,
        0xff,
        0xf0,
      ]);
      expect(
        () => toBytes(BlockSize.blockSize16, 1048576, m: false),
        throwsA(isA<UnknownCriticalOptionException>()),
      );
    });

    test('Combined', () {
      /// Converts a BlockOption with the specified parameters to a byte array
      /// and back and checks that the result is the same as the original.
      void testCombined(
        final BlockSize szx,
        final int num, {
        required final bool m,
      }) {
        final block = Block1Option.fromParts(num, szx, m: m);
        final copy = Block1Option.parse(block.byteValue);
        expect(block.szx, copy.szx);
        expect(block.m, copy.m);
        expect(block.num, copy.num);
      }

      testCombined(BlockSize.blockSize16, 0, m: false);
      testCombined(BlockSize.blockSize16, 1, m: false);
      testCombined(BlockSize.blockSize16, 15, m: false);
      testCombined(BlockSize.blockSize16, 16, m: false);
      testCombined(BlockSize.blockSize16, 79, m: false);
      testCombined(BlockSize.blockSize16, 113, m: false);

      testCombined(BlockSize.blockSize16, 26387, m: false);
      testCombined(BlockSize.blockSize16, 1048575, m: false);

      expect(
        () => testCombined(BlockSize.blockSize16, 1048576, m: false),
        throwsA(isA<UnknownCriticalOptionException>()),
      );
    });
  });
}
