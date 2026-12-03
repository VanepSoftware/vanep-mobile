import 'dart:convert';

import 'package:vanep_mobile/core/network/api_problem.dart';

String readProblemDetail(Object? body) {
  return ApiProblem.fromResponseBody(body).detailText;
}

String readProblemField(Object? body) {
  return ApiProblem.fromResponseBody(body).field ?? '';
}

String readProblemCode(Object? body) {
  return ApiProblem.fromResponseBody(body).code ?? '';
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
