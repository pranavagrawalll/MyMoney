const allowedOrigins = new Set(['https://pranavagrawalll.github.io']);
const rateWindows = new Map<string, { startedAt: number; count: number }>();
const maxFeedBytes = 1_000_000;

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
      service_name: 'news-proxy',
      status,
      latency_ms: latencyMs,
      message: `HTTP ${statusCode}`,
      meta: { http_status: statusCode },
    }),
  }).catch(() => {});
}

const feeds = [
  {
    category: 'Scam Alerts',
    source: 'Scam & Fraud Alerts',
    url: 'https://news.google.com/rss/search?q=India+%22digital+arrest%22+OR+%22fake+CBI%22+OR+%22fake+police%22+OR+WhatsApp+scam+OR+Telegram+scam&hl=en-IN&gl=IN&ceid=IN%3Aen',
  },
  {
    category: 'Scam Alerts',
    source: 'UPI & OTP Fraud Alerts',
    url: 'https://news.google.com/rss/search?q=India+UPI+fraud+OR+OTP+scam+OR+phishing+OR+%22SIM+swap%22+OR+%22fake+KYC%22&hl=en-IN&gl=IN&ceid=IN%3Aen',
  },
  {
    category: 'Cyber Crime',
    source: 'Cybersecurity India',
    url: 'https://news.google.com/rss/search?q=India+cyberattack+OR+%22data+breach%22+OR+%22data+leak%22+OR+bank+outage+OR+payment+outage&hl=en-IN&gl=IN&ceid=IN%3Aen',
  },
  {
    category: 'Finance',
    source: 'Personal Finance India',
    url: 'https://news.google.com/rss/search?q=India+%22credit+card%22+rule+OR+%22UPI+limit%22+OR+%22bank+charges%22+OR+EPFO+OR+FD+rates+OR+tax+alert&hl=en-IN&gl=IN&ceid=IN%3Aen',
  },
  {
    category: 'Finance',
    source: 'Indian Markets & Money',
    url: 'https://news.google.com/rss/search?q=India+stock+markets+Nifty+Sensex+gold+personal+finance&hl=en-IN&gl=IN&ceid=IN%3Aen',
  },
  {
    category: 'RBI & Policy',
    source: 'Reserve Bank of India',
    url: 'https://www.rbi.org.in/pressreleases_rss.xml',
  },
  {
    category: 'RBI & Policy',
    source: 'SEBI & Regulators',
    url: 'https://news.google.com/rss/search?q=site%3Asebi.gov.in+investor+alert+OR+press+release&hl=en-IN&gl=IN&ceid=IN%3Aen',
  },
];

function originAllowed(origin: string): boolean {
  if (allowedOrigins.has(origin)) return true;
  return /^https?:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/.test(origin);
}

function corsHeaders(origin: string | null): Headers {
  const headers = new Headers({
    'Access-Control-Allow-Headers': 'apikey, authorization, content-type, x-client-info',
    'Access-Control-Allow-Methods': 'GET, OPTIONS',
    'Cache-Control': 'no-store',
    'Vary': 'Origin',
  });
  if (origin && originAllowed(origin)) {
    headers.set('Access-Control-Allow-Origin', origin);
  }
  return headers;
}

function jsonResponse(status: number, body: unknown, cors: Headers): Response {
  cors.set('Content-Type', 'application/json; charset=utf-8');
  return new Response(JSON.stringify(body), { status, headers: cors });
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
    return true;
  }
  current.count += 1;
  if (rateWindows.size > 2000) {
    for (const [entryKey, window] of rateWindows) {
      if (now - window.startedAt >= 60_000) rateWindows.delete(entryKey);
    }
  }
  return current.count <= 20;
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
    if (total > maxFeedBytes) {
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

function decodeEntities(value: string): string {
  return value
    .replace(/&#x([\da-f]{1,6});/gi, (_, hex: string) => {
      const codePoint = Number.parseInt(hex, 16);
      return validCodePoint(codePoint) ? String.fromCodePoint(codePoint) : ' ';
    })
    .replace(/&#(\d{1,7});/g, (_, decimal: string) => {
      const codePoint = Number.parseInt(decimal, 10);
      return validCodePoint(codePoint) ? String.fromCodePoint(codePoint) : ' ';
    })
    .replace(/&nbsp;/gi, ' ')
    .replace(/&amp;/gi, '&')
    .replace(/&quot;/gi, '"')
    .replace(/&#39;|&apos;/gi, "'")
    .replace(/&lt;/gi, '<')
    .replace(/&gt;/gi, '>');
}

function decodeXml(value: string): string {
  return decodeEntities(value.replace(/<!\[CDATA\[([\s\S]*?)\]\]>/g, '$1'))
    .replace(/<[^>]*>/g, ' ')
    .replace(/[\u0000-\u001f\s]+/g, ' ')
    .trim();
}

function cleanFeedText(value: string): string {
  let text = value.replace(/<!\[CDATA\[([\s\S]*?)\]\]>/g, '$1');
  for (let pass = 0; pass < 3; pass += 1) {
    const decoded = decodeEntities(text);
    if (decoded === text) break;
    text = decoded;
  }
  return text
    .replace(/<(script|style)\b[^>]*>[\s\S]*?<\/\1>/gi, ' ')
    .replace(/<[^>]*>/g, ' ')
    .replace(/\b(?:https?:\/\/|www\.)\S+/gi, ' ')
    .replace(/[\u0000-\u001f\s]+/g, ' ')
    .trim();
}

function validCodePoint(value: number): boolean {
  return value >= 0 && value <= 0x10ffff && !(value >= 0xd800 && value <= 0xdfff);
}

function tagText(xml: string, tag: string): string {
  const match = new RegExp(`<${tag}(?:\\s[^>]*)?>([\\s\\S]*?)<\\/${tag}>`, 'i')
    .exec(xml);
  return match ? cleanFeedText(match[1]) : '';
}

function rawTagText(xml: string, tag: string): string {
  const match = new RegExp(`<${tag}(?:\\s[^>]*)?>([\\s\\S]*?)<\\/${tag}>`, 'i')
    .exec(xml);
  return match ? decodeXml(match[1]) : '';
}

function normalizedText(value: string): string {
  return value.toLowerCase().replace(/[^a-z0-9]+/g, ' ').trim();
}

function truncateSummary(value: string): string {
  const summary = value.replace(/\s+/g, ' ').trim();
  if (summary.length <= 260) return summary;
  const boundary = summary.lastIndexOf(' ', 257);
  return `${summary.slice(0, boundary > 170 ? boundary : 257).trimEnd()}…`;
}

function parseFeed(
  xml: string,
  category: string,
  fallbackSource: string,
): Array<Record<string, string>> {
  const entries = xml.match(/<(?:item|entry)\b[\s\S]*?<\/(?:item|entry)>/gi) ?? [];
  const results: Array<Record<string, string>> = [];
  for (const entry of entries) {
    const headline = tagText(entry, 'title');
    const rawLink = rawTagText(entry, 'link') ||
      /<link\b[^>]*href=["']([^"']+)["']/i.exec(entry)?.[1] || '';
    const rawDate = tagText(entry, 'pubDate') ||
      tagText(entry, 'published') || tagText(entry, 'updated');
    const publishedAt = new Date(rawDate);
    let url: URL;
    try {
      url = new URL(decodeXml(rawLink));
    } catch (_) {
      continue;
    }
    if (
      !headline ||
      url.protocol !== 'https:' ||
      url.username ||
      url.password ||
      !Number.isFinite(publishedAt.getTime()) ||
      publishedAt.getTime() > Date.now() + 86_400_000
    ) {
      continue;
    }
    const source = tagText(entry, 'source') || fallbackSource;
    const rawSummary = tagText(entry, 'description') || tagText(entry, 'summary');
    const summary = truncateSummary(
      !rawSummary || normalizedText(rawSummary) === normalizedText(headline)
        ? `Tap Read to open the full story on ${source}.`
        : rawSummary,
    );
    results.push({
      headline,
      summary,
      source,
      publishedAt: publishedAt.toISOString(),
      category,
      url: url.toString(),
    });
  }
  return results;
}

async function fetchFeed(feed: (typeof feeds)[number]) {
  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), 12_000);
  try {
    const response = await fetch(feed.url, {
      redirect: 'follow',
      signal: controller.signal,
      headers: {
        'Accept': 'application/rss+xml, application/atom+xml, application/xml, text/xml;q=0.9, */*;q=0.8',
        'User-Agent': 'Mozilla/5.0 (compatible; MyMoneyFinanceNews/1.0; +https://pranavagrawalll.github.io/MyMoney/)',
        'Accept-Language': 'en-IN,en;q=0.9',
      },
    });
    if (!response.ok) return [];
    const buffer = await readLimitedBody(response);
    if (buffer == null) return [];
    return parseFeed(new TextDecoder().decode(buffer), feed.category, feed.source);
  } catch (_) {
    return [];
  } finally {
    clearTimeout(timeout);
  }
}

async function handleNewsRequest(request: Request): Promise<Response> {
  const origin = request.headers.get('origin');
  const cors = corsHeaders(origin);
  if (origin && !originAllowed(origin)) {
    return jsonResponse(403, { error: 'Origin not allowed' }, cors);
  }
  if (request.method === 'OPTIONS') return new Response(null, { headers: cors });
  if (request.method !== 'GET') {
    return jsonResponse(405, { error: 'Method not allowed' }, cors);
  }
  if (!underRateLimit(clientKey(request))) {
    cors.set('Retry-After', '60');
    return jsonResponse(429, { error: 'News refresh limit reached' }, cors);
  }

  const feedResults = await Promise.all(feeds.map(fetchFeed));
  const uniqueByUrl = new Map<string, Record<string, string>>();
  const uniqueByHeadline = new Map<string, string>();
  for (const item of feedResults.flat()) {
    const urlKey = item.url.toLowerCase().trim();
    const headKey = normalizedText(item.headline);
    if (uniqueByUrl.has(urlKey)) continue;
    if (headKey && uniqueByHeadline.has(headKey)) continue;
    uniqueByUrl.set(urlKey, item);
    if (headKey) uniqueByHeadline.set(headKey, urlKey);
  }
  const categoryWeight = (category: string): number => {
    if (category === 'Scam Alerts') return 3;
    if (category === 'Cyber Crime') return 2;
    if (category === 'Finance') return 1;
    return 0;
  };
  const sixHoursMs = 6 * 3_600_000;
  const items = [...uniqueByUrl.values()]
    .sort((a, b) => {
      const aScore = Date.parse(a.publishedAt) + categoryWeight(a.category) * sixHoursMs;
      const bScore = Date.parse(b.publishedAt) + categoryWeight(b.category) * sixHoursMs;
      return bScore - aScore;
    })
    .slice(0, 60);
  if (items.length === 0) {
    return jsonResponse(503, { error: 'News sources are temporarily unavailable' }, cors);
  }
  cors.set('Cache-Control', 'public, max-age=300');
  return jsonResponse(200, { items, fetchedAt: new Date().toISOString() }, cors);
}

Deno.serve(async (request) => {
  const startedAt = performance.now();
  const response = await handleNewsRequest(request);
  recordHealth(response.status, Math.round(performance.now() - startedAt));
  return response;
});