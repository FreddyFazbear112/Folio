import express from "express";
import crypto from "node:crypto";
import cors from "cors";
import helmet from "helmet";
import pg from "pg";
import admin from "firebase-admin";

const { Pool } = pg;
const app = express();
const port = Number(process.env.PORT || 8080);
const pool = new Pool({ connectionString: process.env.DATABASE_URL, ssl: process.env.PGSSLMODE === "require" ? { rejectUnauthorized: true } : undefined });

if (process.env.FIREBASE_SERVICE_ACCOUNT_JSON) {
  const serviceAccount = JSON.parse(process.env.FIREBASE_SERVICE_ACCOUNT_JSON);
  admin.initializeApp({ credential: admin.credential.cert(serviceAccount) });
} else if (process.env.GOOGLE_APPLICATION_CREDENTIALS) {
  admin.initializeApp({ credential: admin.credential.applicationDefault() });
}

app.disable("x-powered-by");
app.use(helmet());
const origins = (process.env.CORS_ORIGINS || "*").split(",").map(value => value.trim());
app.use(cors({ origin: origins.includes("*") ? true : origins }));
app.use(express.json({ limit: "256kb" }));

const schema = `
CREATE TABLE IF NOT EXISTS profiles (
  user_id TEXT PRIMARY KEY,
  name TEXT NOT NULL DEFAULT '',
  bio TEXT NOT NULL DEFAULT '',
  avatar_url TEXT,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE TABLE IF NOT EXISTS posts (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  author_id TEXT NOT NULL REFERENCES profiles(user_id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  book TEXT NOT NULL DEFAULT '',
  body TEXT NOT NULL,
  post_type TEXT NOT NULL DEFAULT 'note' CHECK (post_type IN ('note','review')),
  rating SMALLINT CHECK (rating IS NULL OR rating BETWEEN 1 AND 5),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS posts_created_at_idx ON posts(created_at DESC);
CREATE TABLE IF NOT EXISTS comments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  post_id UUID NOT NULL REFERENCES posts(id) ON DELETE CASCADE,
  author_id TEXT NOT NULL REFERENCES profiles(user_id) ON DELETE CASCADE,
  body TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS comments_post_created_idx ON comments(post_id, created_at);
CREATE TABLE IF NOT EXISTS post_likes (
  post_id UUID NOT NULL REFERENCES posts(id) ON DELETE CASCADE,
  user_id TEXT NOT NULL REFERENCES profiles(user_id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY(post_id, user_id)
);
`;
await pool.query(schema);

async function requireUser(req, res, next) {
  try {
    const header = req.headers.authorization || "";
    const token = header.startsWith("Bearer ") ? header.slice(7) : "";
    if (!token || !admin.apps.length) return res.status(401).json({ error: "Sign-in required." });
    req.user = await admin.auth().verifyIdToken(token);
    next();
  } catch {
    res.status(401).json({ error: "Your sign-in has expired. Please sign in again." });
  }
}

function text(value, max) {
  return typeof value === "string" ? value.trim().slice(0, max) : "";
}
async function ensureProfile(user) {
  const name = text(user.name || user.displayName || user.email?.split("@")[0] || "Reader", 60);
  const avatarURL = text(user.picture || user.photoURL || "", 2048) || null;
  await pool.query(
    "INSERT INTO profiles(user_id,name,avatar_url) VALUES($1,$2,$3) ON CONFLICT(user_id) DO NOTHING",
    [user.uid, name, avatarURL]
  );
}

app.get("/healthz", async (_req, res) => {
  try { await pool.query("SELECT 1"); res.json({ ok: true, service: "folio-api" }); }
  catch { res.status(503).json({ ok: false }); }
});

app.get("/v1/posts", async (req, res) => {
  try {
    const result = await pool.query(`
      SELECT p.id, p.title, p.book, p.body, p.post_type AS "postType", p.rating,
             p.created_at AS "createdAt", pr.name, '@' || regexp_replace(lower(pr.name), '[^a-z0-9]', '', 'g') AS handle,
             (SELECT COUNT(*)::int FROM post_likes l WHERE l.post_id=p.id) AS likes,
             LEFT(pr.name,1) AS mark
      FROM posts p JOIN profiles pr ON pr.user_id=p.author_id
      ORDER BY p.created_at DESC LIMIT 60`);
    res.json({ posts: result.rows });
  } catch { res.status(500).json({ error: "Couldn't load the reading room." }); }
});

app.post("/v1/posts", requireUser, async (req, res) => {
  const title = text(req.body?.title, 120);
  const book = text(req.body?.book, 180);
  const body = text(req.body?.body, 4000);
  const postType = req.body?.postType === "review" ? "review" : "note";
  const rating = postType === "review" ? Number(req.body?.rating) : null;
  if (!body || (postType === "review" && (!Number.isInteger(rating) || rating < 1 || rating > 5))) {
    return res.status(400).json({ error: "Add a note and a valid review rating." });
  }
  try {
    await ensureProfile({ ...req.user, name: text(req.body?.name, 60) || req.user.name });
    const result = await pool.query(
      "INSERT INTO posts(author_id,title,book,body,post_type,rating) VALUES($1,$2,$3,$4,$5,$6) RETURNING id",
      [req.user.uid, title || (postType === "review" ? "A reader's review" : "A reading note"), book, body, postType, rating]
    );
    res.status(201).json({ id: result.rows[0].id });
  } catch { res.status(500).json({ error: "Couldn't publish your note." }); }
});

app.get("/v1/posts/:id/comments", async (req, res) => {
  try {
    const result = await pool.query(
      `SELECT c.id,c.body,c.created_at AS "createdAt",p.name AS "displayName"
       FROM comments c JOIN profiles p ON p.user_id=c.author_id
       WHERE c.post_id=$1 ORDER BY c.created_at ASC LIMIT 100`, [req.params.id]);
    res.json({ comments: result.rows });
  } catch { res.status(404).json({ error: "Conversation not found." }); }
});

app.post("/v1/posts/:id/comments", requireUser, async (req, res) => {
  const body = text(req.body?.body, 2000);
  if (!body) return res.status(400).json({ error: "Write a comment first." });
  try {
    await ensureProfile(req.user);
    const result = await pool.query(
      "INSERT INTO comments(post_id,author_id,body) VALUES($1,$2,$3) RETURNING id",
      [req.params.id, req.user.uid, body]);
    res.status(201).json({ id: result.rows[0].id });
  } catch { res.status(404).json({ error: "Couldn't add a comment to that post." }); }
});

app.put("/v1/posts/:id/like", requireUser, async (req, res) => {
  try {
    await ensureProfile(req.user);
    await pool.query("INSERT INTO post_likes(post_id,user_id) VALUES($1,$2) ON CONFLICT DO NOTHING", [req.params.id, req.user.uid]);
    const count = await pool.query("SELECT COUNT(*)::int AS likes FROM post_likes WHERE post_id=$1", [req.params.id]);
    res.json({ liked: true, likes: count.rows[0].likes });
  } catch { res.status(404).json({ error: "Post not found." }); }
});

app.delete("/v1/posts/:id/like", requireUser, async (req, res) => {
  try {
    await pool.query("DELETE FROM post_likes WHERE post_id=$1 AND user_id=$2", [req.params.id, req.user.uid]);
    const count = await pool.query("SELECT COUNT(*)::int AS likes FROM post_likes WHERE post_id=$1", [req.params.id]);
    res.json({ liked: false, likes: count.rows[0].likes });
  } catch { res.status(404).json({ error: "Post not found." }); }
});

app.get("/v1/me/profile", requireUser, async (req, res) => {
  try {
    await ensureProfile(req.user);
    const result = await pool.query(
      'SELECT name,bio,avatar_url AS "avatarURL" FROM profiles WHERE user_id=$1',
      [req.user.uid]
    );
    res.json({ profile: result.rows[0] });
  } catch {
    res.status(500).json({ error: "Couldn't load your reader profile." });
  }
});

app.get("/v1/profiles/:id", async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT name,bio,avatar_url AS "avatarURL" FROM profiles WHERE user_id=$1', [req.params.id]);
    if (!result.rowCount) return res.status(404).json({ error: "Reader not found." });
    res.json({ profile: result.rows[0] });
  } catch { res.status(500).json({ error: "Couldn't load this profile." }); }
});

app.put("/v1/me/profile", requireUser, async (req, res) => {
  const name = text(req.body?.name, 60);
  const bio = text(req.body?.bio, 240);
  const avatarURL = text(req.body?.avatarURL, 2048) || null;
  if (!name) return res.status(400).json({ error: "Add a reader name." });
  try {
    const result = await pool.query(
      `INSERT INTO profiles(user_id,name,bio,avatar_url,updated_at) VALUES($1,$2,$3,$4,NOW())
       ON CONFLICT(user_id) DO UPDATE SET name=EXCLUDED.name,bio=EXCLUDED.bio,avatar_url=EXCLUDED.avatar_url,updated_at=NOW()
       RETURNING name,bio`, [req.user.uid, name, bio, avatarURL]);
    res.json({ profile: result.rows[0] });
  } catch { res.status(500).json({ error: "Couldn't save your profile." }); }
});


// Steam OpenID: the browser goes to Steam itself. Folio never handles Steam passwords.
const steamLoginStates = new Map();
const steamSessionSecret = () => process.env.STEAM_SESSION_SECRET || "";
const steamBaseURL = () => (process.env.PUBLIC_API_URL || process.env.RENDER_EXTERNAL_URL || "").replace(/\/$/, "");

function signSteamSession(steamID) {
  const expires = Math.floor(Date.now() / 1000) + 60 * 60 * 24 * 30;
  const nonce = crypto.randomBytes(12).toString("hex");
  const payload = `${steamID}.${expires}.${nonce}`;
  const signature = crypto.createHmac("sha256", steamSessionSecret()).update(payload).digest("base64url");
  return `${payload}.${signature}`;
}
function requireSteamUser(req, res, next) {
  const token = (req.headers.authorization || "").replace(/^Bearer\s+/i, "");
  const parts = token.split(".");
  if (!steamSessionSecret() || parts.length !== 4) return res.status(401).json({ error: "Sign in with Steam again." });
  const [steamID, expires, nonce, signature] = parts;
  if (!/^\d{17}$/.test(steamID) || !/^\d+$/.test(expires) || Number(expires) < Math.floor(Date.now() / 1000)) {
    return res.status(401).json({ error: "Your Steam session expired. Sign in again." });
  }
  const payload = `${steamID}.${expires}.${nonce}`;
  const expected = crypto.createHmac("sha256", steamSessionSecret()).update(payload).digest();
  let actual;
  try { actual = Buffer.from(signature, "base64url"); } catch { return res.status(401).json({ error: "Invalid Steam session." }); }
  if (actual.length !== expected.length || !crypto.timingSafeEqual(actual, expected)) return res.status(401).json({ error: "Invalid Steam session." });
  req.steamID = steamID;
  next();
}

app.get("/v1/steam/auth/start", (req, res) => {
  const base = steamBaseURL();
  if (!base || !steamSessionSecret()) return res.status(503).send("Steam website sign-in is not configured on Folio's server.");
  const state = crypto.randomBytes(24).toString("hex");
  steamLoginStates.set(state, Date.now() + 10 * 60 * 1000);
  const returnTo = `${base}/v1/steam/auth/callback?state=${encodeURIComponent(state)}`;
  const params = new URLSearchParams({
    "openid.ns": "http://specs.openid.net/auth/2.0",
    "openid.mode": "checkid_setup",
    "openid.return_to": returnTo,
    "openid.realm": base,
    "openid.identity": "http://specs.openid.net/auth/2.0/identifier_select",
    "openid.claimed_id": "http://specs.openid.net/auth/2.0/identifier_select"
  });
  res.redirect(302, `https://steamcommunity.com/openid/login?${params}`);
});

app.get("/v1/steam/auth/callback", async (req, res) => {
  const state = String(req.query.state || "");
  const expiresAt = steamLoginStates.get(state);
  steamLoginStates.delete(state);
  if (!expiresAt || expiresAt < Date.now()) return res.status(400).send("Steam sign-in expired. Return to Folio and try again.");
  const claimedID = String(req.query["openid.claimed_id"] || "");
  const match = claimedID.match(/^https?:\/\/steamcommunity\.com\/openid\/id\/(\d{17})$/);
  if (req.query["openid.mode"] !== "id_res" || !match) return res.status(401).send("Steam did not return a valid account.");
  try {
    const verification = new URLSearchParams();
    for (const [key, value] of Object.entries(req.query)) {
      if (key.startsWith("openid.") && typeof value === "string") verification.set(key, value);
    }
    verification.set("openid.mode", "check_authentication");
    const upstream = await fetch("https://steamcommunity.com/openid/login", {
      method: "POST",
      headers: { "Content-Type": "application/x-www-form-urlencoded", "Accept": "text/plain" },
      body: verification,
      signal: AbortSignal.timeout(15000)
    });
    const body = await upstream.text();
    if (!upstream.ok || !/\bis_valid:true\b/.test(body)) return res.status(401).send("Steam could not verify this login.");
    const steamID = match[1];
    const token = signSteamSession(steamID);
    res.set("Cache-Control", "no-store");
    res.redirect(302, `folio://steam-auth?steamID=${steamID}&token=${encodeURIComponent(token)}`);
  } catch {
    res.status(502).send("Couldn't verify Steam right now. Please try again.");
  }
});

app.get("/v1/steam/games", requireSteamUser, async (req, res) => {
  const steamID = req.steamID;
  if (!/^\d{17}$/.test(steamID)) return res.status(400).json({ error: "Enter a valid SteamID64." });
  const key = process.env.STEAM_WEB_API_KEY;
  if (!key) return res.status(503).json({ error: "Steam sync is not configured on the Folio server yet." });
  try {
    const url = new URL("https://api.steampowered.com/IPlayerService/GetOwnedGames/v1/");
    url.search = new URLSearchParams({ key, steamid: steamID, include_appinfo: "1", include_played_free_games: "1", format: "json" });
    const upstream = await fetch(url, { signal: AbortSignal.timeout(20000) });
    if (!upstream.ok) return res.status(502).json({ error: "Steam couldn't return this library right now." });
    const payload = await upstream.json();
    if (!Array.isArray(payload?.response?.games)) return res.status(403).json({ error: "Your Steam Game details must be public to show your library." });
    res.set("Cache-Control", "private, max-age=60");
    res.json(payload);
  } catch {
    res.status(502).json({ error: "Couldn't reach Steam. Try syncing again." });
  }
});

app.get("/v1/steam/games/:appID/details", requireSteamUser, async (req, res) => {
  const appID = String(req.params.appID || "");
  if (!/^\d{1,10}$/.test(appID)) return res.status(400).json({ error: "Invalid Steam game." });
  try {
    const url = new URL("https://store.steampowered.com/api/appdetails/");
    url.search = new URLSearchParams({ appids: appID, cc: "us", l: "en" });
    const upstream = await fetch(url, { signal: AbortSignal.timeout(15000) });
    if (!upstream.ok) return res.status(502).json({ error: "Steam Store details are temporarily unavailable." });
    const payload = await upstream.json();
    const entry = payload?.[appID];
    if (!entry?.success || !entry?.data) return res.status(404).json({ error: "Steam Store details are unavailable for this game." });
    res.set("Cache-Control", "public, max-age=3600");
    res.json(entry.data);
  } catch {
    res.status(502).json({ error: "Couldn't load the Steam Store details." });
  }
});

app.get("/v1/steam/games/:appID/achievements", requireSteamUser, async (req, res) => {
  const steamID = req.steamID;
  const appID = String(req.params.appID || "");
  if (!/^\d{17}$/.test(steamID) || !/^\d{1,10}$/.test(appID)) {
    return res.status(400).json({ error: "Invalid Steam account or game." });
  }
  const key = process.env.STEAM_WEB_API_KEY;
  if (!key) return res.status(503).json({ error: "Steam sync is not configured on the Folio server yet." });
  try {
    const url = new URL("https://api.steampowered.com/ISteamUserStats/GetPlayerAchievements/v1/");
    url.search = new URLSearchParams({ key, steamid: steamID, appid: appID, l: "english", format: "json" });
    const upstream = await fetch(url, { signal: AbortSignal.timeout(20000) });
    if (!upstream.ok) return res.status(502).json({ error: "Steam couldn't return achievements for this game." });
    const payload = await upstream.json();
    if (!payload?.playerstats?.success) return res.status(404).json({ error: "Steam doesn't expose achievement data for this game." });
    res.set("Cache-Control", "private, max-age=60");
    res.json(payload);
  } catch {
    res.status(502).json({ error: "Couldn't reach Steam. Try again." });
  }
});

app.listen(port, "0.0.0.0", () => console.log(`Folio API listening on :${port}`));
