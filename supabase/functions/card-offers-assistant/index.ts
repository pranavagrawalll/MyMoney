const allowedOrigins = new Set(['https://pranavagrawalll.github.io']);
const requestWindows = new Map<string, { startedAt: number; count: number }>();

function makeCorsHeaders(origin: string | null): Headers {
  const headers = new Headers({
    'Access-Control-Allow-Headers': 'authorization, apikey, content-type, x-client-info',
    'Access-Control-Allow-Methods': 'POST, OPTIONS',
    'Vary': 'Origin',
    'Content-Type': 'application/json',
  });
  if (
    origin &&
    (allowedOrigins.has(origin) ||
      /^https?:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/.test(origin))
  ) {
    headers.set('Access-Control-Allow-Origin', origin);
  }
  return headers;
}

function underRateLimit(userId: string): boolean {
  const now = Date.now();
  const current = requestWindows.get(userId);
  if (!current || now - current.startedAt >= 60_000) {
    if (requestWindows.size >= 2000) {
      for (const [key, win] of requestWindows) {
        if (now - win.startedAt >= 60_000) requestWindows.delete(key);
      }
    }
    requestWindows.set(userId, { startedAt: now, count: 1 });
    return true;
  }
  current.count += 1;
  return current.count <= 15;
}

function geminiModelChain(): string[] {
  const configured = (Deno.env.get('GEMINI_MODEL') ?? '').trim();
  const defaults = [
    'gemini-3.5-flash-lite',
    'gemini-3.6-flash',
    'gemini-3.8-flash',
    'gemini-2.5-flash-lite',
  ];
  return Array.from(new Set(configured ? [configured, ...defaults] : defaults));
}

function sanitizeErrorSnippet(raw: string): string {
  return raw
    .replaceAll(/AIza[0-9A-Za-z_-]+/g, '[redacted]')
    .replaceAll(/\s+/g, ' ')
    .trim()
    .slice(0, 180);
}

interface SourceLink {
  title: string;
  url: string;
}

function extractGroundingSources(result: Record<string, unknown>): SourceLink[] {
  const candidates = Array.isArray(result.candidates) ? result.candidates : [];
  const first = candidates[0] as {
    groundingMetadata?: {
      groundingChunks?: Array<{ web?: { uri?: string; title?: string } }>;
    };
  } | undefined;
  const chunks = first?.groundingMetadata?.groundingChunks ?? [];
  const seen = new Set<string>();
  const sources: SourceLink[] = [];
  for (const chunk of chunks) {
    const uri = chunk?.web?.uri?.trim();
    if (!uri || !uri.startsWith('http') || seen.has(uri)) continue;
    seen.add(uri);
    sources.push({
      title: (chunk?.web?.title?.trim() || uri).slice(0, 90),
      url: uri,
    });
    if (sources.length >= 6) break;
  }
  return sources;
}

function extractReply(result: Record<string, unknown>): string {
  const candidates = Array.isArray(result.candidates) ? result.candidates : [];
  const first = candidates[0] as {
    content?: { parts?: Array<{ text?: string; thought?: boolean }> };
  } | undefined;
  const parts = Array.isArray(first?.content?.parts) ? first!.content!.parts! : [];
  return parts
    .filter((p) => !p?.thought && typeof p?.text === 'string')
    .map((p) => p.text ?? '')
    .join('\n')
    .trim();
}

Deno.serve(async (request) => {
  const origin = request.headers.get('origin');
  const jsonHeaders = makeCorsHeaders(origin);
  if (origin && !jsonHeaders.has('Access-Control-Allow-Origin')) {
    return new Response(
      JSON.stringify({ error: 'Origin not allowed' }),
      { status: 403, headers: jsonHeaders },
    );
  }
  if (request.method === 'OPTIONS') return new Response(null, { headers: jsonHeaders });
  if (request.method !== 'POST') {
    return new Response(
      JSON.stringify({ error: 'Method not allowed' }),
      { status: 405, headers: jsonHeaders },
    );
  }

  const authorization = request.headers.get('Authorization') ?? '';
  const bearer = authorization.startsWith('Bearer ')
    ? authorization.substring('Bearer '.length).trim()
    : '';
  const supabaseUrl = Deno.env.get('SUPABASE_URL') ?? '';
  const anonKey = Deno.env.get('SUPABASE_ANON_KEY') ?? '';
  if (!bearer || !supabaseUrl || !anonKey) {
    return new Response(
      JSON.stringify({ error: 'Sign-in required', fallbackReason: 'missing_auth' }),
      { status: 401, headers: jsonHeaders },
    );
  }

  try {
    const userRes = await fetch(`${supabaseUrl.replace(/\/$/, '')}/auth/v1/user`, {
      signal: AbortSignal.timeout(8_000),
      headers: { apikey: anonKey, Authorization: `Bearer ${bearer}` },
    });
    if (!userRes.ok) {
      return new Response(
        JSON.stringify({ error: 'Sign-in required', fallbackReason: 'auth_failed' }),
        { status: 401, headers: jsonHeaders },
      );
    }
    const userData = await userRes.json();
    const userId = userData?.id;
    if (typeof userId !== 'string' || !underRateLimit(userId)) {
      return new Response(
        JSON.stringify({ error: 'Please wait before trying again', fallbackReason: 'rate_limited' }),
        { status: 429, headers: jsonHeaders },
      );
    }

    const body = await request.json().catch(() => null) as Record<string, unknown> | null;
    const cardName = typeof body?.cardName === 'string' ? body.cardName.trim() : '';
    const pointsRaw = body?.pointsBalance;
    const pointsBalance = typeof pointsRaw === 'number' && Number.isFinite(pointsRaw) && pointsRaw >= 0
      ? Math.round(pointsRaw)
      : 0;
    if (!cardName || cardName.length > 120) {
      return new Response(
        JSON.stringify({ error: 'Please enter a valid card name.' }),
        { status: 400, headers: jsonHeaders },
      );
    }

    const apiKey = (Deno.env.get('GEMINI_API_KEY') ?? '').trim();
    if (!apiKey) {
      return new Response(
        JSON.stringify({ error: 'AI provider not configured', fallbackReason: 'missing_api_key' }),
        { status: 503, headers: jsonHeaders },
      );
    }

    const pointsInstruction = pointsBalance > 0
      ? `The user currently holds **${pointsBalance.toLocaleString('en-IN')} reward points** on this card. Include a dedicated section **"Reward Points Optimizer (${pointsBalance.toLocaleString('en-IN')} pts)"** estimating approximate ₹ value per redemption path (e.g., flights/hotels/SmartBuy/transfer partners vs. vouchers vs. low-value statement credit) and highlight the highest-value path.`
      : 'No reward points balance was provided. Briefly explain how points are normally earned and redeemed best on this card.';

    const prompt = [
      `Provide a concise, well-structured, up-to-date overview of the Indian credit/debit card: **${cardName}**.`,
      'Use clean Markdown sections with bullet points:',
      '1. **Key Discounts & Offers** (dining, travel, shopping, fuel/everyday spend)',
      '2. **Airport Lounge Access & Spend Criteria** (domestic & international, quarterly/annual caps, spend thresholds if any)',
      '3. **Fee Waiver & Milestone Perks** (annual fee waiver spend target, milestone vouchers/points)',
      `4. ${pointsInstruction}`,
      'Keep every figure grounded in current bank policy if found via search. If a detail is unverified or varies by variant, state it plainly. Do not fabricate guaranteed offers.',
      'End with: "Offers and redemption policies can change — verify with your issuing bank before transacting."',
    ].join('\n\n');

    const models = geminiModelChain();
    const attempts: string[] = [];

    for (const model of models) {
      for (const useGrounding of [true, false]) {
        try {
          const payload: Record<string, unknown> = {
            contents: [{ role: 'user', parts: [{ text: prompt }] }],
            generationConfig: { temperature: 0.3, maxOutputTokens: 1800 },
          };
          if (useGrounding) {
            payload.tools = [{ googleSearch: {} }];
          }
          const res = await fetch(
            `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(model)}:generateContent`,
            {
              signal: AbortSignal.timeout(22_000),
              method: 'POST',
              headers: {
                'Content-Type': 'application/json',
                'x-goog-api-key': apiKey,
              },
              body: JSON.stringify(payload),
            },
          );
          if (!res.ok) {
            const snippet = sanitizeErrorSnippet(await res.text().catch(() => ''));
            attempts.push(`${model}:${useGrounding ? 'search' : 'plain'}:http_${res.status}:${snippet}`);
            if (res.status === 401 || res.status === 403) break;
            continue;
          }
          const data = await res.json() as Record<string, unknown>;
          const reply = extractReply(data);
          if (!reply) {
            attempts.push(`${model}:${useGrounding ? 'search' : 'plain'}:empty`);
            continue;
          }
          const sources = useGrounding ? extractGroundingSources(data) : [];
          return new Response(
            JSON.stringify({
              reply,
              sources,
              grounded: useGrounding && sources.length > 0,
              provider: 'gemini',
              model,
              checkedAt: new Date().toISOString(),
            }),
            { status: 200, headers: jsonHeaders },
          );
        } catch (err) {
          const msg = sanitizeErrorSnippet(err instanceof Error ? err.message : String(err));
          attempts.push(`${model}:${useGrounding ? 'search' : 'plain'}:err:${msg}`);
        }
      }
    }

    return new Response(
      JSON.stringify({
        error: 'Could not fetch live card benefits right now.',
        fallbackReason: attempts[0] ?? 'all_models_failed',
      }),
      { status: 502, headers: jsonHeaders },
    );
  } catch (err) {
    return new Response(
      JSON.stringify({
        error: 'Card offers lookup failed',
        fallbackReason: sanitizeErrorSnippet(err instanceof Error ? err.message : String(err)),
      }),
      { status: 500, headers: jsonHeaders },
    );
  }
});
