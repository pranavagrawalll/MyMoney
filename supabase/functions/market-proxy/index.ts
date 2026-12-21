/// Secure CORS proxy for the three public market publishers used by MyMoney.
/// It is deliberately not a general-purpose proxy.
const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'GET, OPTIONS',
};

const targets: Record<string, string> = {
  westmetall: 'https://www.westmetall.com/en/markdaten.php?action=table&field=LME_Cu_cash',
  nationalrecycling: 'https://www.nationalrecycling.in/scrap-rates/',
  groww: 'https://groww.in/',
};

const allowedHosts = new Set([
  'www.westmetall.com',
  'www.nationalrecycling.in',
  'groww.in',
]);

function resolveTarget(requestUrl: URL): URL | null {
  const named = requestUrl.searchParams.get('target');
  if (named && targets[named]) return new URL(targets[named]);

  const raw = requestUrl.searchParams.get('url');
  if (!raw) return null;
  try {
    const upstream = new URL(raw);
    if (upstream.protocol !== 'https:' || !allowedHosts.has(upstream.hostname)) {
      return null;
    }
    return upstream;
  } catch (_) {
    return null;
  }
}

Deno.serve(async (request) => {
  if (request.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders });
  if (request.method !== 'GET') {
    return new Response(JSON.stringify({ error: 'Method not allowed' }), {
      status: 405,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  const upstream = resolveTarget(new URL(request.url));
  if (!upstream) {
    return new Response(JSON.stringify({ error: 'Unsupported market target' }), {
      status: 400,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  try {
    const response = await fetch(upstream, {
      headers: {
        'Accept': 'application/json,text/html,application/xhtml+xml,*/*;q=0.8',
        'User-Agent': 'MyMoneyMarketProxy/1.0',
      },
    });
    const headers = new Headers(corsHeaders);
    headers.set('Content-Type', response.headers.get('content-type') ?? 'text/plain; charset=utf-8');
    headers.set('Cache-Control', 'public, max-age=300');
    return new Response(response.body, { status: response.status, headers });
  } catch (_) {
    return new Response(JSON.stringify({ error: 'Upstream market source unavailable' }), {
      status: 502,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }
});
