bool get supportsCollectionPasskeys => false;
String? get collectionAccessKey => null;
void setCollectionAccessKey(String value) {}
Future<String> useCollectionPasskey(String options, {required bool register}) =>
    Future.error(UnsupportedError('Passkeys require a supported web browser.'));
