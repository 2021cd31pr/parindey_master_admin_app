window.parindeyUsePasskey = async function (optionsJson, register) {
  const options = JSON.parse(optionsJson);
  const publicKey = register
    ? PublicKeyCredential.parseCreationOptionsFromJSON(options.publicKey)
    : PublicKeyCredential.parseRequestOptionsFromJSON(options.publicKey);
  const credential = register
    ? await navigator.credentials.create({ publicKey })
    : await navigator.credentials.get({ publicKey });
  if (!credential) throw new Error('Passkey operation was cancelled');
  return JSON.stringify(credential.toJSON());
};
