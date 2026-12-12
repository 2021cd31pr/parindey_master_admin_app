import 'dart:js_interop';

import 'package:web/web.dart' as web;

const _storageKey = 'parindey.masterAdmin.riderCollectionSession';

bool get supportsCollectionPasskeys => true;

String? get collectionAccessKey => web.window.sessionStorage.getItem(_storageKey);

void setCollectionAccessKey(String value) =>
    web.window.sessionStorage.setItem(_storageKey, value);

@JS('parindeyUsePasskey')
external JSPromise<JSString> _usePasskey(JSString options, JSBoolean register);

Future<String> useCollectionPasskey(String options, {required bool register}) async =>
    (await _usePasskey(options.toJS, register.toJS).toDart).toDart;
