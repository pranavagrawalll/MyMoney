import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const verifyToken = Deno.env.get('WHATSAPP_VERIFY_TOKEN') ?? '';
const appSecret = Deno.env.get('META_APP_SECRET') ?? '';
const twilioAuthToken = Deno.env.get('TWILIO_AUTH_TOKEN') ?? '';
const whatsappAccessToken = Deno.env.get('WHATSAPP_ACCESS_TOKEN') ?? '';
const whatsappPhoneNumberId = Deno.env.get('WHATSAPP_PHONE_NUMBER_ID') ?? '';
const graphApiVersion = Deno.env.get('WHATSAPP_GRAPH_API_VERSION') ?? 'v22.0';
const supabaseUrl = Deno.env.get('SUPABASE_URL') ?? '';
const twilioWebhookUrl =
  `${supabaseUrl.replace(/\/$/, '')}/functions/v1/whatsapp-reverse-otp`;
const supabase = createClient(
  supabaseUrl,
  Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '',
);
const webhookRateWindows = new Map<string, { startedAt: number; count: number }>();
const maxWebhookBodyBytes = 64 * 1024;

function underWebhookRateLimit(request: Request) {
  const key = request.headers.get('cf-connecting-ip') ??
    request.headers.get('x-real-ip') ??
    request.headers.get('x-forwarded-for')?.split(',')[0].trim() ??
    'unknown';
  const now = Date.now();
  const current = webhookRateWindows.get(key);
  if (!current || now - current.startedAt >= 60_000) {
    if (webhookRateWindows.size >= 2000) {
      for (const [entryKey, window] of webhookRateWindows) {
        if (now - window.startedAt >= 60_000) webhookRateWindows.delete(entryKey);
      }
    }
    if (webhookRateWindows.size >= 2000) return false;
    webhookRateWindows.set(key, { startedAt: now, count: 1 });
    return true;
  }
  current.count += 1;
  return current.count <= 120;
}

async function readLimitedBody(request: Request): Promise<string | null> {
  const declaredLength = Number(request.headers.get('content-length') ?? 0);
  if (declaredLength > maxWebhookBodyBytes) return null;
  if (!request.body) return '';
  const reader = request.body.getReader();
  const chunks: Uint8Array[] = [];
  let total = 0;
  while (true) {
    const { done, value } = await reader.read();
    if (done) break;
    total += value.byteLength;
    if (total > maxWebhookBodyBytes) {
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
  return new TextDecoder().decode(body);
}

const encoder = new TextEncoder();
declare const EdgeRuntime: {
  waitUntil(promise: Promise<unknown>): void;
};

async function expectedMetaSignature(raw: string) {
  const key = await crypto.subtle.importKey(
    'raw',
    encoder.encode(appSecret),
    { name: 'HMAC', hash: 'SHA-256' },
    false,
    ['sign'],
  );
  const digest = await crypto.subtle.sign('HMAC', key, encoder.encode(raw));
  return `sha256=${[...new Uint8Array(digest)]
    .map((byte) => byte.toString(16).padStart(2, '0'))
    .join('')}`;
}

function signaturesMatch(expected: string, supplied: string) {
  if (expected.length !== supplied.length) return false;
  const expectedBytes = encoder.encode(expected);
  const suppliedBytes = encoder.encode(supplied);
  let difference = 0;
  for (let index = 0; index < expectedBytes.length; index += 1) {
    difference |= expectedBytes[index] ^ suppliedBytes[index];
  }
  return difference === 0;
}

async function expectedTwilioSignature(params: URLSearchParams) {
  const signedData = [...params.entries()]
    .sort(([left], [right]) => left < right ? -1 : left > right ? 1 : 0)
    .reduce((value, [key, entryValue]) => value + key + entryValue, twilioWebhookUrl);
  const key = await crypto.subtle.importKey(
    'raw',
    encoder.encode(twilioAuthToken),
    { name: 'HMAC', hash: 'SHA-1' },
    false,
    ['sign'],
  );
  const digest = await crypto.subtle.sign('HMAC', key, encoder.encode(signedData));
  return btoa(String.fromCharCode(...new Uint8Array(digest)));
}

async function replyToSender(phoneNumber: string) {
  if (!whatsappAccessToken || !whatsappPhoneNumberId) return;
  try {
    await fetch(
      `https://graph.facebook.com/${graphApiVersion}/${whatsappPhoneNumberId}/messages`,
      {
        signal: AbortSignal.timeout(8_000),
        method: 'POST',
        headers: {
          Authorization: `Bearer ${whatsappAccessToken}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          messaging_product: 'whatsapp',
          to: phoneNumber.replace(/^\+/, ''),
          type: 'text',
          text: { body: 'Your MyMoney phone number has been verified.' },
        }),
      },
    );
  } catch (_) {
    // Verification is complete even if the optional confirmation reply fails.
  }
}

function normalizedPhoneDigits(phoneNumber: unknown) {
  const digits = String(phoneNumber ?? '').replace(/\D/g, '');
  return /^[1-9][0-9]{6,14}$/.test(digits) ? digits : null;
}

function senderMatchesPhone(sender: unknown, storedPhone: unknown) {
  const senderDigits = normalizedPhoneDigits(sender);
  const storedDigits = normalizedPhoneDigits(storedPhone);
  if (senderDigits == null || storedDigits == null) return false;
  return senderDigits === storedDigits ||
    (senderDigits.length >= 10 &&
      storedDigits.length >= 10 &&
      senderDigits.slice(-10) === storedDigits.slice(-10));
}

async function processMessage(sender: unknown, messageBody: unknown) {
  const senderDigits = String(sender ?? '').replace(/\D/g, '');
  const phoneNumber = `+${senderDigits}`;
  const body = String(messageBody ?? '');
  const code = body.match(/\bMM-[0-9]{6}\b/i)?.[0]?.toUpperCase();
  if (!code || normalizedPhoneDigits(phoneNumber) == null) return;

  const now = new Date().toISOString();
  const { data: challenges, error: lookupError } = await supabase
    .from('phone_verifications')
    .select('id,user_id,phone_number')
    .eq('code', code)
    .eq('verified', false)
    .gt('expires_at', now)
    .order('created_at', { ascending: false });
  if (lookupError || !challenges) return;
  const challenge = challenges.find((candidate) =>
    senderMatchesPhone(senderDigits, candidate.phone_number)
  );
  if (!challenge) return;

  const { data: verifiedChallenge, error: updateError } = await supabase
    .from('phone_verifications')
    .update({ verified: true })
    .eq('id', challenge.id)
    .eq('verified', false)
    .select('id')
    .maybeSingle();
  if (updateError || !verifiedChallenge) return;

  const { error: profileError } = await supabase
    .from('user_profiles')
    .update({
      phone_verified: true,
      phone_number: challenge.phone_number,
      updated_at: new Date().toISOString(),
    })
    .eq('user_id', challenge.user_id);
  if (!profileError) await replyToSender(phoneNumber);
}

async function processMessages(payload: any) {
  for (const entry of (payload.entry ?? []).slice(0, 50)) {
    for (const change of (entry.changes ?? []).slice(0, 50)) {
      for (const message of (change.value?.messages ?? []).slice(0, 100)) {
        await processMessage(message.from, message.text?.body);
      }
    }
  }
}

async function processTwilioMessage(params: URLSearchParams) {
  await processMessage(params.get('From'), params.get('Body'));
}

Deno.serve(async (request) => {
  const url = new URL(request.url);
  if (request.method === 'GET') {
    const mode = url.searchParams.get('hub.mode');
    const token = url.searchParams.get('hub.verify_token');
    const challenge = url.searchParams.get('hub.challenge');
    if (
      verifyToken &&
      mode === 'subscribe' &&
      token === verifyToken &&
      challenge != null
    ) {
      return new Response(challenge, { status: 200 });
    }
    return new Response('Forbidden', { status: 403 });
  }

  if (request.method !== 'POST') return new Response('Method not allowed', { status: 405 });
  if (!underWebhookRateLimit(request)) {
    return new Response('Too many requests', {
      status: 429,
      headers: { 'Retry-After': '60' },
    });
  }
  const raw = await readLimitedBody(request);
  if (raw == null) return new Response('Payload too large', { status: 413 });
  const contentType = request.headers.get('content-type')?.toLowerCase() ?? '';
  if (contentType.includes('application/x-www-form-urlencoded')) {
    const params = new URLSearchParams(raw);
    if (!twilioAuthToken) {
      console.error('Twilio webhook signature rejected: missing TWILIO_AUTH_TOKEN', {
        url: twilioWebhookUrl,
      });
      return new Response('Invalid signature', { status: 401 });
    }
    const suppliedSignature = request.headers.get('x-twilio-signature');
    if (!suppliedSignature) {
      console.error('Twilio webhook signature rejected: missing X-Twilio-Signature', {
        url: twilioWebhookUrl,
      });
      return new Response('Invalid signature', { status: 401 });
    }
    const expectedSignature = await expectedTwilioSignature(params);
    if (!signaturesMatch(expectedSignature, suppliedSignature)) {
      console.error('Twilio webhook signature mismatch.');
      return new Response('Invalid signature', { status: 401 });
    }
    EdgeRuntime.waitUntil(
      processTwilioMessage(params).catch((error) => {
        console.error('Twilio WhatsApp webhook processing failed:', error);
      }),
    );
    return new Response('EVENT_RECEIVED', { status: 200 });
  }

  const suppliedMetaSignature = request.headers.get('x-hub-signature-256');
  if (!appSecret) {
    console.error('Meta webhook signature rejected: missing META_APP_SECRET', {
      url: request.url,
    });
    return new Response('Invalid signature', { status: 401 });
  }
  if (!suppliedMetaSignature) {
    console.error('Meta webhook signature rejected: missing X-Hub-Signature-256', {
      url: request.url,
    });
    return new Response('Invalid signature', { status: 401 });
  }
  if (!suppliedMetaSignature.startsWith('sha256=')) {
    console.error('Meta webhook signature rejected: invalid signature format.');
    return new Response('Invalid signature', { status: 401 });
  }
  const computedMetaSignature = await expectedMetaSignature(raw);
  if (!signaturesMatch(computedMetaSignature, suppliedMetaSignature)) {
    console.error('Meta webhook signature mismatch.');
    return new Response('Invalid signature', { status: 401 });
  }

  try {
    const payload = JSON.parse(raw);
    if (
      payload?.object !== 'whatsapp_business_account' ||
      !Array.isArray(payload.entry) ||
      payload.entry.length > 50
    ) {
      return new Response('EVENT_RECEIVED', { status: 200 });
    }
    EdgeRuntime.waitUntil(
      processMessages(payload).catch((error) => {
        console.error('Meta WhatsApp webhook processing failed:', error);
      }),
    );
  } catch (_) {
    // Meta retries failed webhooks. Return success for malformed user messages.
  }
  return new Response('EVENT_RECEIVED', { status: 200 });
});
