import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';

// Exercise the exact JavaScript sent by Dart to Android's WebView.
const source = readFileSync(new URL('../lib/core/net/page_fetch.dart', import.meta.url), 'utf8');
const script = source.match(/const pageFetchScript = r'''([\s\S]*?)''';/)[1];
const AsyncFunction = Object.getPrototypeOf(async function () {}).constructor;
const execute = new AsyncFunction('url', 'extra', 'location', 'fetch', 'setTimeout', 'clearTimeout', script);

function harness(fetch, origin = 'https://claude.ai') {
  let timer;
  let cleared = false;
  return {
    run: (url = `${origin}/api/organizations`, headers = {}) => execute(
      url, headers, { origin }, fetch,
      (callback, delay) => {
        assert.equal(delay, 20000);
        timer = callback;
        return 1;
      },
      id => { assert.equal(id, 1); cleared = true; },
    ),
    expire: () => timer(),
    cleared: () => cleared,
  };
}

test('authenticated fetch preserves credentials, headers and response', async () => {
  const h = harness(async (url, options) => {
    assert.equal(url, 'https://claude.ai/api/organizations');
    assert.equal(options.credentials, 'include');
    assert.equal(options.redirect, 'error');
    assert.equal(options.headers.Accept, 'application/json');
    assert.equal(options.headers.Authorization, 'Bearer fake-test-token');
    return new Response('[{"capabilities":["chat"]}]', { headers: { 'content-type': 'application/json' } });
  });
  const result = JSON.parse(await h.run(undefined, { Authorization: 'Bearer fake-test-token' }));
  assert.equal(result.status, 200);
  assert.equal(result.cf, false);
  assert.deepEqual(JSON.parse(result.body), [{ capabilities: ['chat'] }]);
  assert.equal(h.cleared(), true);
});

test('Cloudflare header survives even without an HTML body', async () => {
  const h = harness(async () => new Response('{}', {
    status: 403, headers: { 'cf-mitigated': 'challenge', 'content-type': 'application/json' },
  }));
  const result = JSON.parse(await h.run());
  assert.equal(result.status, 403);
  assert.equal(result.cf, true);
});

for (const [name, target, origin] of [
  ['other service', 'https://chatgpt.com/api/auth/session', 'https://claude.ai'],
  ['redirected login page', 'https://claude.ai/api/organizations', 'https://accounts.google.com'],
  ['unencrypted page', 'http://claude.ai/api/organizations', 'http://claude.ai'],
]) {
  test(`rejects ${name} before sending a request`, async () => {
    const h = harness(() => assert.fail('must not fetch'), origin);
    await assert.rejects(h.run(target), /wrong-origin/);
  });
}

test('stalled request is aborted and timer is cleared', async () => {
  const h = harness((url, options) => new Promise((resolve, reject) => {
    options.signal.addEventListener('abort', () => reject(new Error('aborted')));
  }));
  const request = h.run();
  h.expire();
  await assert.rejects(request, /aborted/);
  assert.equal(h.cleared(), true);
});

test('network or redirect rejection clears timer', async () => {
  const h = harness(async () => { throw new Error('redirect blocked'); });
  await assert.rejects(h.run(), /redirect blocked/);
  assert.equal(h.cleared(), true);
});
