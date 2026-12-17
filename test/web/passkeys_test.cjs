const { test } = require('node:test');
const assert = require('node:assert/strict');
const { webcrypto } = require('node:crypto');
globalThis.crypto = webcrypto;
globalThis.location = { origin: 'https://diary.test', hostname: 'diary.test' };
require('../../web/passkeys.js');
const api = globalThis.diaryPasskeys;
const encode = bytes => Buffer.from(bytes).toString('base64url');

async function fixture({ flags = 5 } = {}) {
  const keys = await crypto.subtle.generateKey({name: 'ECDSA', namedCurve: 'P-256'}, true, ['sign', 'verify']);
  const challenge = crypto.getRandomValues(new Uint8Array(32));
  const clientData = new TextEncoder().encode(JSON.stringify({type: 'webauthn.get', origin: location.origin, challenge: encode(challenge), crossOrigin: false}));
  const authData = new Uint8Array(37);
  authData.set(new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(location.hostname))));
  authData[32] = flags;
  const hash = new Uint8Array(await crypto.subtle.digest('SHA-256', clientData));
  const data = new Uint8Array(authData.length + hash.length);
  data.set(authData); data.set(hash, authData.length);
  const raw = new Uint8Array(await crypto.subtle.sign({name:'ECDSA', hash:'SHA-256'}, keys.privateKey, data));
  function integer(bytes) {
    let part = Buffer.from(bytes); while (part.length > 1 && part[0] === 0) part = part.subarray(1);
    if (part[0] & 128) part = Buffer.concat([Buffer.from([0]), part]);
    return Buffer.concat([Buffer.from([2, part.length]), part]);
  }
  const r = integer(raw.slice(0,32)), s = integer(raw.slice(32));
  const signature = Buffer.concat([Buffer.from([48, r.length+s.length]),r,s]);
  return {record: {id: encode([1,2,3]), publicKey: encode(await crypto.subtle.exportKey('spki', keys.publicKey)), origin: location.origin, rpId: location.hostname}, challenge,
    assertion: {rawId: new Uint8Array([1,2,3]).buffer, response: {clientDataJSON: clientData.buffer, authenticatorData: authData.buffer, signature}}};
}

test('valid assertion verifies locally', async () => { const f=await fixture(); assert.equal(await api.verify(f.record,f.assertion,f.challenge),true); });
test('replayed challenge is rejected', async () => { const f=await fixture(); assert.equal(await api.verify(f.record,f.assertion,new Uint8Array(32)),false); });
test('tampered signature is rejected', async () => { const f=await fixture(); f.assertion.response.signature[10]^=1; assert.equal(await api.verify(f.record,f.assertion,f.challenge),false); });
test('signed synced credential is rejected', async () => { const f=await fixture({flags: 13}); assert.equal(await api.verify(f.record,f.assertion,f.challenge),false); });
test('missing user verification is rejected', async () => { const f=await fixture(); new Uint8Array(f.assertion.response.authenticatorData)[32]=1; assert.equal(await api.verify(f.record,f.assertion,f.challenge),false); });
test('wrong origin is rejected', async () => { const f=await fixture(); f.record.origin='https://other.test'; assert.equal(await api.verify(f.record,f.assertion,f.challenge),false); });
test('wrong relying party is rejected', async () => { const f=await fixture(); f.record.rpId='other.test'; assert.equal(await api.verify(f.record,f.assertion,f.challenge),false); });
test('wrong credential is rejected', async () => { const f=await fixture(); f.assertion.rawId=new Uint8Array([4]).buffer; assert.equal(await api.verify(f.record,f.assertion,f.challenge),false); });
