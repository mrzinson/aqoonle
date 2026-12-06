import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import '../../../core/network/auth_api_service.dart';

class NoInternetFailure extends ApiFailure {
  const NoInternetFailure(super.message);
}

@JS('fetch')
external JSPromise<JSObject> _jsFetch(JSString input, JSObject init);

Stream<List<int>> postSseStream({
  required String url,
  required Map<String, dynamic> body,
  String? token,
}) async* {
  final headers = JSObject();
  headers.setProperty('Content-Type'.toJS, 'application/json'.toJS);
  headers.setProperty('Accept'.toJS, 'text/event-stream'.toJS);
  if (token != null && token.isNotEmpty) {
    headers.setProperty('Authorization'.toJS, 'Bearer $token'.toJS);
  }

  final init = JSObject();
  init.setProperty('method'.toJS, 'POST'.toJS);
  init.setProperty('headers'.toJS, headers);
  init.setProperty('body'.toJS, jsonEncode(body).toJS);

  final JSObject response;
  try {
    response = await _jsFetch(url.toJS, init).toDart;
  } catch (_) {
    throw const NoInternetFailure('No internet connection.');
  }

  final ok = (response.getProperty('ok'.toJS) as JSBoolean?)?.toDart ?? false;
  final status =
      (response.getProperty('status'.toJS) as JSNumber?)?.toDartInt ?? 0;
  if (!ok) {
    throw ApiFailure('Server error ($status). Please try again.');
  }

  final readableBody = response.getProperty('body'.toJS) as JSObject?;
  if (readableBody == null) {
    throw const ApiFailure('Empty response stream.');
  }

  final reader = readableBody.callMethod<JSObject>('getReader'.toJS);
  try {
    while (true) {
      final result =
          await reader.callMethod<JSPromise<JSObject>>('read'.toJS).toDart;
      final done =
          (result.getProperty('done'.toJS) as JSBoolean?)?.toDart ?? true;
      if (done) break;
      final value = result.getProperty('value'.toJS) as JSUint8Array?;
      if (value != null) {
        yield value.toDart;
      }
    }
  } finally {
    try {
      await reader.callMethod<JSPromise<JSAny?>>('cancel'.toJS).toDart;
    } catch (_) {}
  }
}
