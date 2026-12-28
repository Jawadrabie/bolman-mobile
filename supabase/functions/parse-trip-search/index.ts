// Turns a free-text trip search into filters. It only reads: it cannot book or pay.
// NOT DEPLOYED. See README.md in this folder.
import { createClient } from 'npm:@supabase/supabase-js@2.45.4';
import { buildGeminiRequest, readAnswer, readRequest } from './logic.ts';

const TIMEOUT_MS = 6000;
const MODEL = Deno.env.get('GEMINI_MODEL') ?? 'gemini-2.5-flash';

const reply = (status: number, body: unknown) =>
  new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } });

Deno.serve(async (request) => {
  if (request.method !== 'POST') return reply(405, { error: 'method_not_allowed' });

  // Acts as the caller, so row level security and auth.uid() apply.
  const supabase = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_ANON_KEY')!, {
    global: { headers: { Authorization: request.headers.get('Authorization') ?? '' } },
  });
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) return reply(401, { error: 'unauthorised' });

  const input = readRequest(await request.json().catch(() => null));
  if (!input) return reply(400, { error: 'invalid_input' });

  const { data: allowed, error: limitError } = await supabase.rpc('take_trip_search_slot');
  if (limitError) return reply(503, { error: 'unavailable' });
  if (!allowed) return reply(429, { error: 'rate_limited' });

  const { data: cities, error: citiesError } = await supabase.from('cities').select('id,name').eq('is_active', true);
  if (citiesError || !cities?.length) return reply(503, { error: 'unavailable' });

  try {
    const response = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/${MODEL}:generateContent`,
      {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', 'x-goog-api-key': Deno.env.get('GEMINI_API_KEY')! },
        body: JSON.stringify(buildGeminiRequest(input.text, input.today, cities)),
        signal: AbortSignal.timeout(TIMEOUT_MS),
      },
    );
    if (!response.ok) {
      console.error('Gemini status', response.status);
      return reply(502, { error: 'model_unavailable' });
    }
    const result = await response.json();
    const text = result?.candidates?.[0]?.content?.parts?.[0]?.text ?? 'null';
    return reply(200, readAnswer(JSON.parse(text), input.today, cities));
  } catch (error) {
    // The user's text is personal, so only the kind of failure is logged.
    console.error('Trip search failed:', error instanceof Error ? error.name : 'unknown');
    return reply(502, { error: 'model_unavailable' });
  }
});
