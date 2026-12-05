// Firebase Cloud Messaging (FCM) HTTP v1 sender. No SDK: a service account signs a short JWT, Google
// swaps it for an access token (cached for its hour), and each note is one POST.
//
// Secret: FCM_SERVICE_ACCOUNT, the whole JSON key file of a Firebase service account (Firebase
// console, Project settings, Service accounts, Generate new private key). Never commit it.

interface ServiceAccount { project_id: string; client_email: string; private_key: string }

let cached: { token: string; until: number } | null = null;

const b64url = (b: ArrayBuffer | Uint8Array | string) => {
  const bytes = typeof b === "string" ? new TextEncoder().encode(b) : new Uint8Array(b);
  let s = "";
  for (const x of bytes) s += String.fromCharCode(x);
  return btoa(s).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
};

export function serviceAccount(): ServiceAccount | null {
  const raw = Deno.env.get("FCM_SERVICE_ACCOUNT");
  if (!raw) return null;
  return JSON.parse(raw) as ServiceAccount;
}

async function accessToken(sa: ServiceAccount): Promise<string> {
  if (cached && cached.until > Date.now() + 60_000) return cached.token;
  const now = Math.floor(Date.now() / 1000);
  const header = b64url(JSON.stringify({ alg: "RS256", typ: "JWT" }));
  const claims = b64url(JSON.stringify({
    iss: sa.client_email, scope: "https://www.googleapis.com/auth/firebase.messaging",
    aud: "https://oauth2.googleapis.com/token", iat: now, exp: now + 3600,
  }));
  const pem = sa.private_key.replace(/-----[^-]+-----/g, "").replace(/\s+/g, "");
  const der = Uint8Array.from(atob(pem), (c) => c.charCodeAt(0));
  const key = await crypto.subtle.importKey("pkcs8", der, { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" }, false, ["sign"]);
  const sig = await crypto.subtle.sign("RSASSA-PKCS1-v1_5", key, new TextEncoder().encode(`${header}.${claims}`));
  const res = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({ grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer", assertion: `${header}.${claims}.${b64url(sig)}` }),
  });
  if (!res.ok) throw new Error(`google token ${res.status}: ${await res.text()}`);
  const j = await res.json();
  cached = { token: j.access_token, until: Date.now() + j.expires_in * 1000 };
  return cached.token;
}

export type SendResult = "sent" | "gone" | "failed";

/** Sends one daily note. "gone" means the token is dead (app uninstalled or token replaced) and the
 *  row should be deleted. Notes play Sitara's own soft bowl tone (chosen by Hitesh, 4 Dec 2026):
 *  on Android through the daily_note channel (and `sound` for phones older than Android 8), on
 *  iPhone through sitara-bowl.caf in the app bundle. */
export async function sendNote(sa: ServiceAccount, token: string, body: string, date: string): Promise<{ result: SendResult; detail?: string }> {
  const message = {
    token,
    notification: { body },
    data: { kind: "daily_note", date },
    android: {
      // ic_stat_sitara is the Bindu silhouette; daily_note is the channel MainActivity creates.
      notification: { icon: "ic_stat_sitara", color: "#1F1D2B", channel_id: "daily_note", tag: "daily_note", sound: "sitara_bowl" },
      ttl: "21600s", // a note older than 6 hours is stale, drop it
    },
    apns: { headers: { "apns-collapse-id": "daily_note", "apns-push-type": "alert" }, payload: { aps: { "thread-id": "daily_note", sound: "sitara-bowl.caf" } } },
  };
  const res = await fetch(`https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`, {
    method: "POST",
    headers: { Authorization: `Bearer ${await accessToken(sa)}`, "Content-Type": "application/json" },
    body: JSON.stringify({ message }),
  });
  if (res.ok) return { result: "sent" };
  const text = await res.text();
  if (res.status === 404 || text.includes("UNREGISTERED") || (res.status === 400 && text.includes("registration token"))) {
    return { result: "gone", detail: text.slice(0, 200) };
  }
  return { result: "failed", detail: `${res.status} ${text.slice(0, 300)}` };
}
