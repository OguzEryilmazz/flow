import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const SUPABASE_SERVICE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

const PROJECT_ID = "flow-app-45274";
const CLIENT_EMAIL = "firebase-adminsdk-fbsvc@flow-app-45274.iam.gserviceaccount.com";
const PRIVATE_KEY = Deno.env.get("FCM_PRIVATE_KEY")!;

async function getAccessToken(): Promise<string> {
  console.log("getAccessToken: başlıyor");

  const pemKey = PRIVATE_KEY.replace(/\\n/g, "\n");
  console.log("PEM key ilk 50 kar:", pemKey.substring(0, 50));

  const binaryKey = pemKey
    .replace("-----BEGIN PRIVATE KEY-----", "")
    .replace("-----END PRIVATE KEY-----", "")
    .replace(/\s/g, "");

  console.log("binaryKey uzunluk:", binaryKey.length);

  const keyData = Uint8Array.from(atob(binaryKey), (c) => c.charCodeAt(0));

  const cryptoKey = await crypto.subtle.importKey(
    "pkcs8",
    keyData,
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"]
  );
  console.log("cryptoKey oluşturuldu");

  const now = Math.floor(Date.now() / 1000);
  const header = { alg: "RS256", typ: "JWT" };
  const payload = {
    iss: CLIENT_EMAIL,
    scope: "https://www.googleapis.com/auth/firebase.messaging",
    aud: "https://oauth2.googleapis.com/token",
    exp: now + 3600,
    iat: now,
  };

  const encode = (obj: object) =>
    btoa(JSON.stringify(obj))
      .replace(/\+/g, "-")
      .replace(/\//g, "_")
      .replace(/=+$/, "");

  const headerB64 = encode(header);
  const payloadB64 = encode(payload);
  const signingInput = `${headerB64}.${payloadB64}`;

  const signature = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    cryptoKey,
    new TextEncoder().encode(signingInput)
  );

  const sigB64 = btoa(String.fromCharCode(...new Uint8Array(signature)))
    .replace(/\+/g, "-")
    .replace(/\//g, "_")
    .replace(/=+$/, "");

  const jwt = `${signingInput}.${sigB64}`;
  console.log("JWT oluşturuldu, token isteği atılıyor");

  const tokenRes = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: `grant_type=urn:ietf:params:oauth:grant-type:jwt-bearer&assertion=${jwt}`,
  });

  const tokenData = await tokenRes.json();
  console.log("Token yanıtı:", JSON.stringify(tokenData).substring(0, 200));

  if (!tokenData.access_token) {
    throw new Error(`Access token alınamadı: ${JSON.stringify(tokenData)}`);
  }

  return tokenData.access_token;
}

serve(async (req) => {
  console.log("=== send-nudge çağrıldı ===");
  try {
    const body = await req.json();
    console.log("Body:", JSON.stringify(body));

    const { receiver_id, sender_name } = body;

    if (!receiver_id || !sender_name) {
      return new Response(JSON.stringify({ error: "Eksik parametre" }), {
        status: 400,
        headers: { "Content-Type": "application/json" },
      });
    }

    console.log("Supabase'den token alınıyor, receiver_id:", receiver_id);
    const supabase = createClient(SUPABASE_URL, SUPABASE_SERVICE_KEY);
    const { data: user, error } = await supabase
      .from("users")
      .select("fcm_token")
      .eq("id", receiver_id)
      .single();

    console.log("Supabase yanıtı:", JSON.stringify({ user, error }));

    if (error || !user?.fcm_token) {
      return new Response(JSON.stringify({ error: "Token bulunamadı", detail: error }), {
        status: 404,
        headers: { "Content-Type": "application/json" },
      });
    }

    console.log("FCM token bulundu, access token alınıyor");
    const accessToken = await getAccessToken();
    console.log("Access token alındı");

    const fcmBody = {
      message: {
        token: user.fcm_token,
        notification: {
          title: "💧 Su içme vakti!",
          body: `${sender_name} seni su içmeye davet etti!`,
        },
        data: {
          type: "nudge",
          sender_name: sender_name,
        },
      },
    };

    console.log("FCM isteği atılıyor");
    const fcmRes = await fetch(
      `https://fcm.googleapis.com/v1/projects/${PROJECT_ID}/messages:send`,
      {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Authorization: `Bearer ${accessToken}`,
        },
        body: JSON.stringify(fcmBody),
      }
    );

    const fcmData = await fcmRes.json();
    console.log("FCM yanıtı:", JSON.stringify(fcmData));

    if (fcmRes.status !== 200) {
      throw new Error(`FCM hata: ${JSON.stringify(fcmData)}`);
    }

    return new Response(JSON.stringify({ success: true, fcm: fcmData }), {
      status: 200,
      headers: { "Content-Type": "application/json" },
    });
  } catch (e) {
    console.error("HATA:", String(e));
    return new Response(JSON.stringify({ error: String(e) }), {
      status: 500,
      headers: { "Content-Type": "application/json" },
    });
  }
});