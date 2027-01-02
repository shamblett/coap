import 'package:coap/src/option/option.dart';
import 'package:coap/src/option/string_option.dart';
import 'package:coap/src/option/uri_converters.dart';
import 'package:test/test.dart';

void main() {
  List<Object?> queries(final String uri) =>
      uriToOptions(
        Uri.parse(uri),
        null,
      ).whereType<QueryOption>().map((final option) => option.value).toList();

  test('Repeated query arguments are all kept', () {
    expect(queries('coap://h/p?a=1&a=2&b'), ['a=1', 'a=2', 'b']);
  });

  test('Query arguments are percent decoded once', () {
    expect(queries('coap://h/p?q=a+b'), ['q=a+b']);
    expect(queries('coap://h/p?q=a%20b%26c'), ['q=a b&c']);
    expect(queries('coap://h/p?q=%2541'), ['q=%41']);
    expect(queries('coap://h/p?q='), ['q=']);
  });
}
