/* Offline WebAuthn UI lock. Public keys stay in this browser's secure store.
 * This does not encrypt the diary or protect against same-origin script compromise.
 */
(() => {
  'use strict';
  const bytes = value => new Uint8Array(value);
  const encode = value => btoa(String.fromCharCode(...bytes(value)))
    .replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
  const decode = value => Uint8Array.from(atob(value.replace(/-/g, '+').replace(/_/g, '/')), c => c.charCodeAt(0));
  const equal = (a, b) => a.length === b.length && a.every((v, i) => v === b[i]);
  const hash = async value => bytes(await crypto.subtle.digest('SHA-256', value));
  const random = () => crypto.getRandomValues(new Uint8Array(32));
  const supported = () => globalThis.isSecureContext === true &&
    typeof PublicKeyCredential !== 'undefined' && !!navigator.credentials && !!crypto.subtle;

  function clientMatches(data, type, challenge) {
    const client = JSON.parse(new TextDecoder().decode(data));
    return client.type === type && client.challenge === encode(challenge) &&
      client.origin === location.origin && client.crossOrigin !== true;
  }

  // WebAuthn supplies ASN.1 DER; Web Crypto expects fixed-width r || s.
  function rawSignature(value) {
    const der = bytes(value);
    if (der[0] !== 0x30 || der[1] !== der.length - 2) throw new Error('Invalid signature');
    let offset = 2;
    const out = new Uint8Array(64);
    for (let i = 0; i < 2; i++) {
      if (der[offset++] !== 2) throw new Error('Invalid integer');
      const length = der[offset++];
      let part = der.slice(offset, offset + length);
      offset += length;
      if (part.length === 33 && part[0] === 0) part = part.slice(1);
      if (!part.length || part.length > 32) throw new Error('Invalid length');
      out.set(part, i * 32 + 32 - part.length);
    }
    if (offset !== der.length) throw new Error('Trailing data');
    return out;
  }

  async function verify(record, assertion, challenge) {
    try {
      if (record.origin !== location.origin || record.rpId !== location.hostname ||
          encode(assertion.rawId) !== record.id) return false;
      const response = assertion.response;
      if (!clientMatches(response.clientDataJSON, 'webauthn.get', challenge)) return false;
      const auth = bytes(response.authenticatorData);
      if (auth.length < 37 || (auth[32] & 5) !== 5 || (auth[32] & 8) !== 0) return false; // UP + UV, device-bound
      if (!equal(auth.slice(0, 32), await hash(new TextEncoder().encode(record.rpId)))) return false;
      const clientHash = await hash(response.clientDataJSON);
      const signed = new Uint8Array(auth.length + clientHash.length);
      signed.set(auth); signed.set(clientHash, auth.length);
      const key = await crypto.subtle.importKey('spki', decode(record.publicKey),
        { name: 'ECDSA', namedCurve: 'P-256' }, false, ['verify']);
      return await crypto.subtle.verify({ name: 'ECDSA', hash: 'SHA-256' }, key,
        rawSignature(response.signature), signed);
    } catch (_) { return false; }
  }

  async function authenticate(recordString) {
    if (!supported()) return false;
    try {
      const record = JSON.parse(recordString);
      const challenge = random();
      const assertion = await navigator.credentials.get({ publicKey: {
        challenge, rpId: location.hostname,
        allowCredentials: [{ type: 'public-key', id: decode(record.id) }],
        userVerification: 'required', timeout: 60000,
      }});
      return assertion !== null && await verify(record, assertion, challenge);
    } catch (_) { return false; }
  }

  async function register() {
    if (!supported()) return null;
    try {
      const challenge = random();
      const credential = await navigator.credentials.create({ publicKey: {
        challenge, rp: { id: location.hostname, name: 'My Diary' },
        user: { id: random(), name: 'local-diary', displayName: 'Local diary' },
        pubKeyCredParams: [{ type: 'public-key', alg: -7 }],
        authenticatorSelection: { authenticatorAttachment: 'platform',
          residentKey: 'discouraged', userVerification: 'required' },
        attestation: 'none', timeout: 60000,
      }});
      if (!credential || !clientMatches(credential.response.clientDataJSON, 'webauthn.create', challenge) ||
          credential.response.getPublicKeyAlgorithm() !== -7) return null;
      const auth = bytes(credential.response.getAuthenticatorData());
      if (auth.length < 37 || (auth[32] & 5) !== 5 || (auth[32] & 8) !== 0 ||
          !equal(auth.slice(0,32), await hash(new TextEncoder().encode(location.hostname)))) return null;
      const publicKey = credential.response.getPublicKey();
      if (!publicKey) return null;
      return JSON.stringify({ id: encode(credential.rawId), publicKey: encode(publicKey),
        origin: location.origin, rpId: location.hostname });
    } catch (_) { return null; }
  }

  globalThis.diaryPasskeys = Object.freeze({ supported, register, authenticate, verify });
})();
