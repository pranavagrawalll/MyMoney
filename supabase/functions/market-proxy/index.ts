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
  reason: string,
  cors: Headers,
  source = 'market-proxy',
): Response {
  cors.set('Content-Type', 'application/json; charset=utf-8');
  return new Response(
    JSON.stringify({ ok: false, source, status, reason, error: reason }),
    { status, headers: cors },
  );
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
  if (hostname === 'www.rbi.org.in') return pathname === '/';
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
  if (hostname === 'query1.finance.yahoo.com') {
    const period1 = Number(searchParams.get('period1'));
    const period2 = Number(searchParams.get('period2'));
    return pathname === '/v8/finance/chart/HG=F' &&
      searchParams.get('interval') === '1d' &&
      Number.isInteger(period1) &&
      Number.isInteger(period2) &&
      period1 > 0 &&
      period2 > period1 &&
      period2 - period1 <= 5 * 366 * 24 * 60 * 60;
  }
  return false;
}

async function fetchText(url: string): Promise<{ response: Response; text: string }> {
  const response = await fetch(url, {
    redirect: 'manual',
    signal: AbortSignal.timeout(8_000),
    headers: {
      'Accept': 'application/json,text/html,application/xhtml+xml,*/*;q=0.8',
      'User-Agent': 'MyMoneyMarketReference/1.0',
    },
  });
  return { response, text: await response.text() };
}

function parseRate(html: string, label: string): number | null {
  const plainText = html
    .replace(/<script\b[^>]*>[\s\S]*?<\/script>/gi, ' ')
    .replace(/<style\b[^>]*>[\s\S]*?<\/style>/gi, ' ')
    .replace(/<[^>]+>/g, ' ')
    .replace(/&nbsp;|&#160;/gi, ' ')
    .replace(/&amp;/gi, '&')
    .replace(/\s+/g, ' ');
  const escapedLabel = label.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
  const match = new RegExp(
    `${escapedLabel}[^\\d]{0,100}(\\d{1,2}(?:\\.\\d{1,2})?)\\s*%`,
    'i',
  ).exec(plainText);
  const rate = Number(match?.[1]);
  return Number.isFinite(rate) && rate > 0 && rate < 40 ? rate : null;
}

async function fetchReferenceInterestRate(): Promise<Record<string, unknown> | null> {
  try {
    const { response, text } = await fetchText('https://www.rbi.org.in/');
    if (response.ok) {
      const repoRate = parseRate(text, 'Policy Repo Rate');
      if (repoRate != null) {
        return {
          ok: true,
          rate: repoRate,
          sourceName: 'Reserve Bank of India — Policy Repo Rate',
          fetchedAt: new Date().toISOString(),
        };
      }
      const bankRate = parseRate(text, 'Bank Rate');
      if (bankRate != null) {
        return {
          ok: true,
          rate: bankRate,
          sourceName: 'Reserve Bank of India — Bank Rate',
          fetchedAt: new Date().toISOString(),
        };
      }
    }
  } catch (_) {
    // Continue to the public JSON and bank HTML fallback sources.
  }

  try {
    const { response, text } = await fetchText(
      'https://api.worldbank.org/v2/country/IND/indicator/FR.INR.DPST?format=json&per_page=60',
    );
    if (!response.ok) throw new Error('World Bank returned a non-success status.');
    const data = JSON.parse(text);
    const rows = Array.isArray(data) && Array.isArray(data[1]) ? data[1] : [];
    const latest = rows.find((row: { value?: unknown }) =>
      typeof row?.value === 'number' && row.value > 0 && row.value < 40
    );
    if (response.ok && latest) {
      return {
        ok: true,
        rate: latest.value,
        sourceName: `World Bank India Deposit Rate (${latest.date ?? 'latest available'})`,
        fetchedAt: new Date().toISOString(),
      };
    }
  } catch (_) {
    // Continue to the bank deposit-rate HTML source.
  }

  try {
    const { response, text } = await fetchText(
      'https://sbi.co.in/web/interest-rates/savings-bank-deposits',
    );
    const rate = response.ok ? parseRate(text, 'Savings Bank Deposit') : null;
    if (rate != null) {
      return {
        ok: true,
        rate,
        sourceName: 'State Bank of India — Savings Bank Deposit Rate',
        fetchedAt: new Date().toISOString(),
      };
    }
  } catch (_) {
    // No configured provider produced a parseable rate.
  }
  return null;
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

async function handleReferenceInterestRate(cors: Headers): Promise<Response> {
  try {
    const quote = await fetchReferenceInterestRate();
    if (!quote) {
      return jsonResponse(
        502,
        'RBI, World Bank, and bank deposit-rate sources returned no parseable quote.',
        cors,
        'RBI/World Bank/SBI interest-rate sources',
      );
    }
    const headers = new Headers(cors);
    headers.set('Content-Type', 'application/json; charset=utf-8');
    headers.set('Cache-Control', 'public, max-age=300');
    return new Response(JSON.stringify(quote), { status: 200, headers });
  } catch (_) {
    return jsonResponse(
      502,
      'Interest-rate sources could not be reached.',
      cors,
      'RBI/World Bank/SBI interest-rate sources',
    );
  }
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

  const requestUrl = new URL(request.url);
  const source = requestUrl.searchParams.get('source');
  if (source !== null) {
    if (source !== 'interest-rate') {
      return jsonResponse(400, 'Unsupported market data source', cors);
    }
    return handleReferenceInterestRate(cors);
  }

  const upstream = resolveTarget(requestUrl);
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
    if (body == null) {
      return jsonResponse(
        413,
        'Market source response is too large.',
        cors,
        upstream.hostname,
      );
    }
    if (!response.ok) {
      return jsonResponse(
        response.status,
        `Market source returned HTTP ${response.status}.`,
        cors,
        upstream.hostname,
      );
    }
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
    return jsonResponse(
      502,
      'Upstream market source unavailable or timed out.',
      cors,
      upstream.hostname,
    );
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
