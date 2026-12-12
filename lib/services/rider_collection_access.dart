export 'rider_collection_access_stub.dart'
    if (dart.library.js_interop) 'rider_collection_access_web.dart';

bool validRiderUpiId(String value) =>
    RegExp(r'^[A-Za-z0-9._-]{1,150}@[A-Za-z0-9.-]{1,49}$').hasMatch(value);
