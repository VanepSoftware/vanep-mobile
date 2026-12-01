import 'dart:convert';

String readProblemDetail(Object? body) {
  final problem = problemOf(body);
  final detail = problem['detail'] ?? problem['message'];
  return detail is String ? detail : '';
}

String readProblemField(Object? body) {
  final field = problemOf(body)['field'];
  return field is String ? field : '';
}

String readProblemCode(Object? body) {
  final code = problemOf(body)['code'];
  return code is String ? code : '';
}

// A request made with ResponseType.bytes (the contract PDF, an image) gets the
// error body as bytes too, so the problem is decoded from them.
Map<Object?, Object?> problemOf(Object? body) {
  if (body is Map) return body;
  if (body is! List<int>) return const {};
  try {
    final decoded = jsonDecode(utf8.decode(body));
    return decoded is Map ? decoded : const {};
  } on FormatException {
    return const {};
  }
}
