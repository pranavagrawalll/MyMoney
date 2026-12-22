/// CORS proxy for the public market-data endpoints used by MyMoney.
/// Hosts and paths are allowlisted; this is not a general-purpose proxy.
const allowedOrigins = new Set([
  'https://pranavagrawalll.github.io',
]);
const rateWindows = new Map<string, { startedAt: number; count: number }>();
const maxBodyBytes = 5 * 1024 * 1024;

function recordHealth(statusCode: number, latencyMs: number): void {
  const url = Deno.env.get('SUPABASE_URL');
  const key = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  if (!url || !key) return;
  const status = statusCode >= 500 ? 'error' : statusCode >= 400 ? 'warning' : 'ok';
  void fetch(`${url}/rest/v1/system_health_logs`, {
    method: 'POST',
    headers: {
      'apikey': key,
      'Authorization': `Bearer ${key}`,
      'Content-Type': 'application/json',
      'Prefer': 'return=minimal',
    },
    body: JSON.stringify({
      service_name: 'market-proxy',
      status,
      latency_ms: latencyMs,
      message: `HTTP ${statusCode}`,
      meta: { http_status: statusCode },
    }),
  }).catch(() => {});
}

function originAllowed(origin: string): boolean {
  if (allowedOrigins.has(origin)) return true;
  return /^https?:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/.test(origin);
}

function corsHeaders(origin: string | null): Headers {
  const headers = new Headers({
    'Access-Control-Allow-Headers': 'apikey, authorization, content-type',
    'Access-Control-Allow-Methods': 'GET, OPTIONS',
    'Vary': 'Origin',
  });
  if (origin && originAllowed(origin)) {
    headers.set('Access-Control-Allow-Origin', origin);
  }
  return headers;
}

function jsonResponse(
  status: number,
  error: string,
  cors: Headers,
): Response {
  cors.set('Content-Type', 'application/json; charset=utf-8');
  return new Response(JSON.stringify({ error }), { status, headers: cors });
}

function allowlistedPath(upstream: URL): boolean {
  const { hostname, pathname, searchParams } = upstream;
  if (hostname === 'api.oropocket.com') return pathname === '/public/prices';
  if (hostname === 'www.westmetall.com') {
    return pathname === '/en/markdaten.php' &&
      searchParams.get('action') === 'table' &&
      searchParams.get('field') === 'LME_Cu_cash';
  }
  if (hostname === 'api.frankfurter.app') {
    return (pathname === '/latest' ||
      /^\/\d{4}-\d{2}-\d{2}\.\.\d{4}-\d{2}-\d{2}$/.test(pathname)) &&
      searchParams.get('from') === 'USD' && searchParams.get('to') === 'INR';
  }
  if (hostname === 'api.worldbank.org') {
    return pathname === '/v2/country/IND/indicator/FR.INR.DPST' &&
      searchParams.get('format') === 'json' &&
      searchParams.get('per_page') === '60';
  }
  if (hostname === 'sbi.co.in') {
    return pathname === '/web/interest-rates/savings-bank-deposits';
  }
  if (hostname === 'www.nationalrecycling.in') {
    return pathname === '/scrap-rates/' || pathname === '/scrap-rates/industrial/';
  }
  if (hostname === 'scrapxtrade.com') {
    return pathname === '/today-ss-stainless-steel-price';
  }
  if (hostname === 'groww.in') {
    return pathname.startsWith('/v1/api/charting_service/v2/chart/delayed/') ||
      pathname.startsWith('/v1/api/search/');
  }
  if (hostname === 'api.mfapi.in') {
    return pathname === '/mf/search' || /^\/mf\/\d+$/.test(pathname);
  }
  if (hostname === 'trackliveprice.com') {
    return /^\/api\/(gold\/(999|916|750)|silver)\.(json|csv)$/.test(pathname);
  }
  if (hostname === 'api.dharun.dev') {
    return pathname === '/v1/bullion/history';
  }
  return false;
}

function resolveTarget(requestUrl: URL): URL | null {
  const raw = requestUrl.searchParams.get('url');
  if (!raw || raw.length > 2048) return null;
  try {
    const upstream = new URL(raw);
    if (
      upstream.protocol !== 'https:' ||
      upstream.username ||
      upstream.password ||
      upstream.hash ||
      !allowlistedPath(upstream)
    ) {
      return null;
    }
    return upstream;
  } catch (_) {
    return null;
  }
}

function clientKey(request: Request): string {
  return request.headers.get('cf-connecting-ip') ??
    request.headers.get('x-real-ip') ??
    request.headers.get('x-forwarded-for')?.split(',')[0].trim() ??
    'unknown';
}

function underRateLimit(key: string): boolean {
  const now = Date.now();
  const current = rateWindows.get(key);
  if (!current || now - current.startedAt >= 60_000) {
    rateWindows.set(key, { startedAt: now, count: 1 });
  } else {
    current.count += 1;
    if (current.count > 30) return false;
  }
  if (rateWindows.size > 2000) {
    for (const [entryKey, window] of rateWindows) {
      if (now - window.startedAt >= 60_000) rateWindows.delete(entryKey);
    }
  }
  return true;
}

async function readLimitedBody(response: Response): Promise<Uint8Array | null> {
  if (!response.body) return new Uint8Array();
  const reader = response.body.getReader();
  const chunks: Uint8Array[] = [];
  let total = 0;
  while (true) {
    const { done, value } = await reader.read();
    if (done) break;
    total += value.byteLength;
    if (total > maxBodyBytes) {
      await reader.cancel();
      return null;
    }
    chunks.push(value);
  }
  const body = new Uint8Array(total);
  let offset = 0;
  for (const chunk of chunks) {
    body.set(chunk, offset);
    offset += chunk.byteLength;
  }
  return body;
}

async function handleMarketRequest(request: Request): Promise<Response> {
  const origin = request.headers.get('origin');
  const cors = corsHeaders(origin);
  if (origin && !originAllowed(origin)) {
    return jsonResponse(403, 'Origin not allowed', cors);
  }
  if (request.method === 'OPTIONS') return new Response(null, { headers: cors });
  if (request.method !== 'GET') {
    return jsonResponse(405, 'Method not allowed', cors);
  }
  if (request.url.length > 4096) {
    return jsonResponse(414, 'Market target is too long', cors);
  }
  if (!underRateLimit(clientKey(request))) {
    cors.set('Retry-After', '60');
    return jsonResponse(429, 'Market data refresh limit reached', cors);
  }

  const upstream = resolveTarget(new URL(request.url));
  if (!upstream) {
    return jsonResponse(400, 'Unsupported market target', cors);
  }

  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), 12_000);
  try {
    const response = await fetch(upstream, {
      redirect: 'manual',
      signal: controller.signal,
      headers: {
        'Accept': upstream.pathname.endsWith('.csv')
          ? 'text/csv'
          : 'application/json,text/html,application/xhtml+xml,*/*;q=0.8',
        'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36',
        'Accept-Language': 'en-IN,en;q=0.9',
      },
    });
    const body = await readLimitedBody(response);
    if (body == null) return jsonResponse(413, 'Market source response is too large', cors);
    const headers = new Headers(cors);
    const contentType = response.headers.get('content-type')?.split(';')[0];
    headers.set(
      'Content-Type',
      contentType && /^(application\/json|text\/html|text\/csv|text\/plain)$/.test(contentType)
        ? contentType
        : 'application/octet-stream',
    );
    if (response.status === 200) headers.set('Cache-Control', 'public, max-age=300');
    return new Response(body, { status: response.status, headers });
  } catch (_) {
    return jsonResponse(502, 'Upstream market source unavailable', cors);
  } finally {
    clearTimeout(timeout);
  }
}

Deno.serve(async (request) => {
  const startedAt = performance.now();
  const response = await handleMarketRequest(request);
  recordHealth(response.status, Math.round(performance.now() - startedAt));
  return response;
});
