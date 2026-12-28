/// Executed in the authenticated page; never reads forms or exposes cookies.
/// `method` and `body` are optional (GET without a body by default).
/// Also tested with Node's built-in runner (test/page_fetch_test.mjs).
const pageFetchScript = r'''
  const target = new URL(url);
  if (target.protocol !== 'https:' || target.origin !== location.origin) {
    throw new Error('wrong-origin');
  }
  const abort = new AbortController();
  const timer = setTimeout(() => abort.abort(), 20000);
  try {
    const init = {
      method: (typeof method === 'string' && method) ? method : 'GET',
      credentials: 'include',
      redirect: 'error',
      signal: abort.signal,
      headers: Object.assign({'Accept': 'application/json'}, extra)
    };
    if (typeof body === 'string') init.body = body;
    const r = await fetch(target.href, init);
    return JSON.stringify({
      status: r.status,
      ct: r.headers.get('content-type'),
      cf: r.headers.get('cf-mitigated') !== null,
      body: await r.text()
    });
  } finally {
    clearTimeout(timer);
  }
''';

/// Injected at document start of the Gemini usage page: keeps a copy of the
/// page's own responses that carry the usage meter (they contain `marker`),
/// and nothing else. Capped so a large page cannot fill memory.
String captureHookScript(String marker) => '''
(function () {
  if (window.__tkzHooked) return;
  window.__tkzHooked = true;
  window.__tkzCaptured = [];
  var M = ${_jsString(marker)};
  function keep(t) {
    if (typeof t === 'string' && t.indexOf(M) >= 0 && window.__tkzCaptured.length < 8) {
      window.__tkzCaptured.push(t.slice(0, 300000));
    }
  }
  var origFetch = window.fetch;
  if (origFetch) {
    window.fetch = function () {
      return origFetch.apply(this, arguments).then(function (r) {
        try { r.clone().text().then(keep, function () {}); } catch (e) {}
        return r;
      });
    };
  }
  var origSend = XMLHttpRequest.prototype.send;
  XMLHttpRequest.prototype.send = function () {
    this.addEventListener('load', function () {
      try { if (this.responseType === '' || this.responseType === 'text') keep(this.responseText); } catch (e) {}
    });
    return origSend.apply(this, arguments);
  };
})();
''';

/// Read back what [captureHookScript] kept, plus inline scripts that carry the
/// marker (the meter may be rendered into the page itself). Returns a JSON
/// string: {host, path, chunks}. Only marked text leaves the page.
String captureReadScript(String marker) => '''
(function () {
  var M = ${_jsString(marker)};
  var chunks = (window.__tkzCaptured || []).slice();
  var scripts = document.scripts || [];
  for (var i = 0; i < scripts.length && chunks.length < 12; i++) {
    var t = scripts[i].textContent || '';
    if (t.indexOf(M) >= 0) chunks.push(t.slice(0, 300000));
  }
  return JSON.stringify({host: location.hostname, path: location.pathname, chunks: chunks});
})()
''';

String _jsString(String s) => "'${s.replaceAll(r'\', r'\\').replaceAll("'", r"\'")}'";
