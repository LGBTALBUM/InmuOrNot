const encoder = new TextEncoder();
const decoder = new TextDecoder();
const context = encoder.encode("inmu-or-not/quiz/v3");

function fromBase64Url(value) {
  const base64 = value.replaceAll("-", "+").replaceAll("_", "/");
  return Uint8Array.from(atob(base64), (character) => character.charCodeAt(0));
}

function toBase64Url(bytes) {
  return btoa(String.fromCharCode(...bytes))
    .replaceAll("+", "-")
    .replaceAll("/", "_")
    .replace(/=+$/, "");
}

async function importKey(secret) {
  if (typeof secret !== "string" || !/^[a-zA-Z0-9_-]{43}$/.test(secret)) {
    throw new Error("QUIZ_SECRET must be a 32-byte base64url secret.");
  }
  return crypto.subtle.importKey("raw", fromBase64Url(secret), "AES-GCM", false, [
    "encrypt",
    "decrypt",
  ]);
}

export async function sealQuiz(session, secret) {
  const iv = crypto.getRandomValues(new Uint8Array(12));
  const key = await importKey(secret);
  const payload = encoder.encode(JSON.stringify(session));
  const ciphertext = await crypto.subtle.encrypt({ name: "AES-GCM", iv, additionalData: context }, key, payload);
  const ticket = new Uint8Array(iv.length + ciphertext.byteLength);
  ticket.set(iv);
  ticket.set(new Uint8Array(ciphertext), iv.length);
  return toBase64Url(ticket);
}

export async function openQuiz(ticket, secret) {
  if (typeof ticket !== "string" || !/^[a-zA-Z0-9_-]{40,2048}$/.test(ticket)) {
    return null;
  }
  const key = await importKey(secret);
  try {
    const bytes = fromBase64Url(ticket);
    const payload = await crypto.subtle.decrypt(
      { name: "AES-GCM", iv: bytes.subarray(0, 12), additionalData: context },
      key,
      bytes.subarray(12),
    );
    return JSON.parse(decoder.decode(payload));
  } catch {
    return null;
  }
}
