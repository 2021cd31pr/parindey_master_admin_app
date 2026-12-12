import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../services/rider_collection_access.dart';

Future<bool> authorizeRiderCollections(BuildContext context, ApiService api) async {
  if (!supportsCollectionPasskeys) return false;
  if (await api.collectionSessionIsValid()) return true;
  final hasPasskey = await api.hasCollectionPasskey();
  if (!context.mounted) return false;
  var setupCode = '';
  var busy = false;
  String? error;

  final allowed = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, update) => AlertDialog(
        title: Text(hasPasskey ? 'Approve rider UPI access' : 'Set up your rider UPI passkey'),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(hasPasskey
                ? 'Confirm with your passkey to save UPI details.'
                : 'Enter your one-time setup code, then create a passkey for this page.'),
            if (!hasPasskey)
              TextField(
                enabled: !busy,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                decoration: const InputDecoration(labelText: 'One-time setup code'),
                onChanged: (value) => update(() => setupCode = value.trim()),
              ),
            if (error != null) Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: busy || (!hasPasskey && setupCode.isEmpty) ? null : () async {
              update(() {
                busy = true;
                error = null;
              });
              try {
                await api.authorizeCollectionPasskey(setupCode: hasPasskey ? null : setupCode);
                if (dialogContext.mounted) Navigator.pop(dialogContext, true);
              } catch (failure) {
                if (dialogContext.mounted) {
                  update(() {
                    busy = false;
                    error = failure is StateError
                        ? failure.message.toString()
                        : 'Passkey approval did not complete. Try again using an updated browser.';
                  });
                }
              }
            },
            child: Text(busy ? 'Waiting for passkey…' : hasPasskey ? 'Use passkey' : 'Create passkey'),
          ),
        ],
      ),
    ),
  );
  return allowed == true;
}
