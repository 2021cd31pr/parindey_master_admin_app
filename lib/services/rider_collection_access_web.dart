import 'package:web/web.dart' as web;

const _parameter = '#collection-access=';
const _storageKey = 'parindey.masterAdmin.collectionAccess';

String? get collectionAccessKey {
  final browser = web.window;
  final fragment = browser.location.hash;
  if (fragment.startsWith(_parameter)) {
    final key = fragment.substring(_parameter.length);
    browser.history.replaceState(null, '',
        '${browser.location.pathname}${browser.location.search}');
    if (RegExp(r'^[a-f0-9]{64}$').hasMatch(key)) {
      browser.sessionStorage.setItem(_storageKey, key);
    }
  }
  return browser.sessionStorage.getItem(_storageKey);
}
