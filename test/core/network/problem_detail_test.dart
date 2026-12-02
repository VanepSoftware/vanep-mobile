import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/network/problem_detail.dart';

void main() {
  const problem = {
    'code': 'contract.document.not_ready',
    'detail': 'O documento ainda não está pronto.',
    'field': 'token',
  };

  test('reads the problem from a map', () {
    expect(readProblemCode(problem), 'contract.document.not_ready');
    expect(readProblemDetail(problem), 'O documento ainda não está pronto.');
    expect(readProblemField(problem), 'token');
  });

  test('reads the problem from the bytes of a bytes request', () {
    final bytes = Uint8List.fromList(utf8.encode(jsonEncode(problem)));

    expect(readProblemCode(bytes), 'contract.document.not_ready');
    expect(readProblemDetail(bytes), 'O documento ainda não está pronto.');
    expect(readProblemField(bytes), 'token');
  });

  test('bytes that are not a JSON object have no problem', () {
    expect(readProblemCode(utf8.encode('<html>erro</html>')), '');
    expect(readProblemCode(utf8.encode('[1, 2]')), '');
    expect(readProblemCode([0xff, 0xfe]), '');
  });

  test('anything else has no problem', () {
    expect(readProblemCode(null), '');
    expect(readProblemCode('contract.document.not_ready'), '');
    expect(readProblemCode({'code': 7}), '');
  });
}
