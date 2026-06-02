import { serve } from 'https://deno.land/std@0.168.0/http/server.ts'
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const GEMINI_API_KEY = Deno.env.get('GEMINI_API_KEY')!
const MODEL = 'gemini-2.5-flash'
const GEMINI_URL = `https://generativelanguage.googleapis.com/v1beta/models/${MODEL}:generateContent?key=${GEMINI_API_KEY}`

serve(async (req) => {
  const authHeader = req.headers.get('Authorization')
  if (!authHeader) {
    return new Response(JSON.stringify({ error: 'Unauthorized' }), { status: 401 })
  }

  const supabase = createClient(
    Deno.env.get('SUPABASE_URL')!,
    Deno.env.get('SUPABASE_ANON_KEY')!,
    { global: { headers: { Authorization: authHeader } } }
  )

  const { data: { user }, error } = await supabase.auth.getUser()
  if (error || !user) {
    return new Response(JSON.stringify({ error: 'Unauthorized' }), { status: 401 })
  }

  const { systemPrompt, history, message } = await req.json()

  const contents = [
    ...history.map((m: { role: string; content: string }) => ({
      role: m.role,
      parts: [{ text: m.content }],
    })),
    { role: 'user', parts: [{ text: message }] },
  ]

  const geminiRes = await fetch(GEMINI_URL, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      systemInstruction: { parts: [{ text: systemPrompt }] },
      contents,
      generationConfig: {
        maxOutputTokens: 800,
        temperature: 0.7,
        thinkingConfig: { thinkingBudget: 0 },
      },
    }),
  })

  if (!geminiRes.ok) {
    const err = await geminiRes.text()
    console.error(`Gemini error [${MODEL}] status=${geminiRes.status}:`, err)
    return new Response(JSON.stringify({ error: err }), { status: 500 })
  }

  const geminiData = await geminiRes.json()

  const candidate = geminiData.candidates?.[0]
  const finishReason = candidate?.finishReason  // 'STOP' | 'MAX_TOKENS' | 'SAFETY' | ...
  let reply: string = candidate?.content?.parts?.[0]?.text ?? ''

  // MAX_TOKENS: hâlâ kesilmişse (çok nadir) sona nokta ekle ki cümle bozuk görünmesin
  if (finishReason === 'MAX_TOKENS' && reply.length > 0) {
    const last = reply[reply.length - 1]
    if (!['.', '!', '?', '💧', '🌊', '💪', '☀️', '🧊', '💦', '🔥'].includes(last)) {
      reply = reply.trimEnd() + '…'
    }
  }

  if (!reply) {
    reply = '😅 Bir sorun oluştu, tekrar dene.'
  }

  console.log(`finishReason: ${finishReason} | tokens: ${candidate?.tokenCount ?? '?'} | len: ${reply.length}`)

  return new Response(JSON.stringify({ reply }), {
    headers: { 'Content-Type': 'application/json' },
  })
})