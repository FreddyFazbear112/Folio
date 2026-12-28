import express from "express";
import pg from "pg";
import crypto from "node:crypto";

const { Pool } = pg;
const router = express.Router();
const pool = new Pool({ connectionString: process.env.DATABASE_URL, ssl: process.env.PGSSLMODE === "require" ? { rejectUnauthorized: true } : undefined });
const OPENID = "https://steamcommunity.com/openid/login";
const APP_RETURN = "folio://steam-auth";
const PUBLIC_BASE = (process.env.PUBLIC_BASE_URL || "https://folio-api.onrender.com").replace(/\/$/, "");
const SESSION_SECRET = process.env.STEAM_SESSION_SECRET || "";

await pool.query(`
  CREATE TABLE IF NOT EXISTS steam_login_states (
    state TEXT PRIMARY KEY,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    expires_at TIMESTAMPTZ NOT NULL
  );
  CREATE TABLE IF NOT EXISTS steam_login_tickets (
    ticket_hash TEXT PRIMARY KEY,
    steam_id TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    expires_at TIMESTAMPTZ NOT NULL
  );
`);

const sha256 = value => crypto.createHash("sha256").update(value).digest("hex");
const randomToken = () => crypto.randomBytes(32).toString("base64url");
const sign = value => crypto.createHmac("sha256", SESSION_SECRET).update(value).digest("base64url");
function makeSession(steamID) {
  const payload = Buffer.from(JSON.stringify({ sub: steamID, exp: Math.floor(Date.now() / 1000) + 60 * 60 * 24 * 30 })).toString("base64url");
  const unsigned = `folio.${payload}`;
  return `${unsigned}.${sign(unsigned)}`;
}
function verifySession(token) {
  if (!SESSION_SECRET || typeof token !== "string") return null;
  const parts = token.split(".");
  if (parts.length !== 3 || parts[0] !== "folio") return null;
  const unsigned = `${parts[0]}.${parts[1]}`;
  const expected = Buffer.from(sign(unsigned));
  const supplied = Buffer.from(parts[2]);
  if (expected.length !== supplied.length || !crypto.timingSafeEqual(expected, supplied)) return null;
  try {
    const payload = JSON.parse(Buffer.from(parts[1], "base64url").toString("utf8"));
    if (!/^\d{17}$/.test(payload.sub) || payload.exp < Math.floor(Date.now() / 1000)) return null;
    return payload.sub;
  } catch { return null; }
}
function requireSteam(req, res, next) {
  const header = req.headers.authorization || "";
  const steamID = verifySession(header.startsWith("Bearer ") ? header.slice(7) : "");
  if (!steamID) return res.status(401).json({ error: "Your Steam session expired. Sign in again." });
  req.steamID = steamID;
  next();
}
async function steamPlayer(steamID) {
  const key = process.env.STEAM_API_KEY;
  if (!key) return { steamid: steamID, personaname: "Steam reader", profileurl: `https://steamcommunity.com/profiles/${steamID}`, avatarfull: null };
  const url = new URL("https://api.steampowered.com/ISteamUser/GetPlayerSummaries/v2/");
  url.searchParams.set("key", key);
  url.searchParams.set("steamids", steamID);
  const response = await fetch(url, { signal: AbortSignal.timeout(12000) });
  if (!response.ok) throw new Error("Steam profile lookup failed.");
  const json = await response.json();
  const player = json?.response?.players?.[0];
  if (!player) throw new Error("Steam did not return this profile.");
  return { steamid: player.steamid, personaname: player.personaname, profileurl: player.profileurl, avatarfull: player.avatarfull };
}

router.get("/auth", async (req, res) => {
  if (!SESSION_SECRET) return res.status(503).json({ error: "Steam sign-in is not configured on Folio's server yet." });
  const returnTo = String(req.query.return_to || "");
  if (returnTo !== APP_RETURN) return res.status(400).json({ error: "Invalid Folio return address." });
  try {
    const state = randomToken();
    await pool.query("DELETE FROM steam_login_states WHERE expires_at < NOW()");
    await pool.query("INSERT INTO steam_login_states(state,expires_at) VALUES($1,NOW()+INTERVAL '10 minutes')", [state]);
    const callback = `${PUBLIC_BASE}/v1/steam/callback?state=${encodeURIComponent(state)}`;
    const url = new URL(OPENID);
    url.searchParams.set("openid.ns", "http://specs.openid.net/auth/2.0");
    url.searchParams.set("openid.mode", "checkid_setup");
    url.searchParams.set("openid.return_to", callback);
    url.searchParams.set("openid.realm", PUBLIC_BASE);
    url.searchParams.set("openid.identity", "http://specs.openid.net/auth/2.0/identifier_select");
    url.searchParams.set("openid.claimed_id", "http://specs.openid.net/auth/2.0/identifier_select");
    res.redirect(302, url.toString());
  } catch (error) {
    console.error("Steam auth start failed:", error);
    res.status(500).json({ error: "Couldn't start Steam sign-in." });
  }
});

router.get("/callback", async (req, res) => {
  try {
    const state = String(req.query.state || "");
    const params = req.query;
    if (!state || params["openid.mode"] !== "id_res" || params["openid.op_endpoint"] !== OPENID) {
      return res.status(400).send("Steam sign-in was cancelled or returned an invalid response. You can close this page.");
    }
    const callback = `${PUBLIC_BASE}/v1/steam/callback?state=${encodeURIComponent(state)}`;
    if (params["openid.return_to"] !== callback) return res.status(400).send("Steam sign-in state did not match. Please try again.");
    const claimed = String(params["openid.claimed_id"] || "");
    const identity = String(params["openid.identity"] || "");
    const match = claimed.match(/^https:\/\/steamcommunity\.com\/openid\/id\/(\d{17})$/);
    if (!match || identity !== claimed) return res.status(400).send("Steam returned an invalid account identifier.");
    const verification = new URLSearchParams();
    for (const [key, value] of Object.entries(params)) {
      if (key.startsWith("openid.") && typeof value === "string" && key !== "openid.mode") verification.set(key, value);
    }
    verification.set("openid.mode", "check_authentication");
    const checked = await fetch(OPENID, {
      method: "POST",
      headers: { "Content-Type": "application/x-www-form-urlencoded" },
      body: verification,
      signal: AbortSignal.timeout(12000)
    });
    const checkText = await checked.text();
    if (!checked.ok || !/\bis_valid:true\b/.test(checkText)) return res.status(401).send("Steam could not verify this sign-in. Please try again.");
    const consumed = await pool.query("DELETE FROM steam_login_states WHERE state=$1 AND expires_at>NOW() RETURNING state", [state]);
    if (!consumed.rowCount) return res.status(401).send("This Steam sign-in link expired. Start again in Folio.");
    const ticket = randomToken();
    await pool.query("INSERT INTO steam_login_tickets(ticket_hash,steam_id,expires_at) VALUES($1,$2,NOW()+INTERVAL '2 minutes')", [sha256(ticket), match[1]]);
    res.redirect(302, `${APP_RETURN}?ticket=${encodeURIComponent(ticket)}`);
  } catch (error) {
    console.error("Steam callback failed:", error);
    res.status(500).send("Folio couldn't finish Steam sign-in. Please return to the app and try again.");
  }
});

router.post("/session", async (req, res) => {
  try {
    const ticket = typeof req.body?.ticket === "string" ? req.body.ticket : "";
    if (!ticket || ticket.length > 200) return res.status(400).json({ error: "Steam sign-in ticket is missing." });
    const result = await pool.query("DELETE FROM steam_login_tickets WHERE ticket_hash=$1 AND expires_at>NOW() RETURNING steam_id", [sha256(ticket)]);
    if (!result.rowCount) return res.status(401).json({ error: "This Steam sign-in ticket expired or was already used. Please try again." });
    const steamID = result.rows[0].steam_id;
    const profile = await steamPlayer(steamID);
    res.json({ token: makeSession(steamID), profile });
  } catch (error) {
    console.error("Steam session exchange failed:", error);
    res.status(502).json({ error: error.message || "Couldn't finish connecting your Steam account." });
  }
});

router.get("/me", requireSteam, async (req, res) => {
  try { res.json({ profile: await steamPlayer(req.steamID) }); }
  catch (error) { res.status(502).json({ error: error.message || "Couldn't load your Steam profile." }); }
});

router.get("/library", requireSteam, async (req, res) => {
  try {
    const key = process.env.STEAM_API_KEY;
    if (!key) return res.status(503).json({ error: "Folio's server is missing its Steam Web API key." });
    const url = new URL("https://api.steampowered.com/IPlayerService/GetOwnedGames/v1/");
    url.searchParams.set("key", key);
    url.searchParams.set("steamid", req.steamID);
    url.searchParams.set("include_appinfo", "1");
    url.searchParams.set("include_played_free_games", "1");
    const response = await fetch(url, { signal: AbortSignal.timeout(20000) });
    if (!response.ok) throw new Error("Steam's library service is temporarily unavailable.");
    const json = await response.json();
    res.json({ steamid: req.steamID, game_count: json?.response?.game_count || 0, games: json?.response?.games || [] });
  } catch (error) {
    res.status(502).json({ error: error.message || "Couldn't load your Steam library." });
  }
});

router.get("/global-achievements/:appid", async (req, res) => {
  try {
    const appid = String(req.params.appid || "");
    if (!/^\\d{1,10}$/.test(appid)) return res.status(400).json({ error: "Invalid Steam app ID." });
    const url = new URL("https://api.steampowered.com/ISteamUserStats/GetGlobalAchievementPercentagesForApp/v2/");
    url.searchParams.set("gameid", appid);
    const response = await fetch(url, {
      headers: { "Accept": "application/json" },
      signal: AbortSignal.timeout(15000)
    });
    if (!response.ok) throw new Error("Steam's global achievement statistics are temporarily unavailable.");
    const payload = await response.json();
    const achievements = payload?.achievementpercentages?.achievements;
    if (!Array.isArray(achievements)) throw new Error("Steam returned an invalid global achievement response.");
    res.set("Cache-Control", "public, max-age=900, stale-while-revalidate=3600");
    res.json({ achievementpercentages: { achievements } });
  } catch (error) {
    res.status(502).json({ error: error.message || "Couldn't load global achievement statistics." });
  }
});

router.get("/achievements/:appid", requireSteam, async (req, res) => {
  try {
    const key = process.env.STEAM_API_KEY;
    if (!key) return res.status(503).json({ error: "Folio's server is missing its Steam Web API key." });
    const appid = String(req.params.appid || "");
    if (!/^\d{1,10}$/.test(appid)) return res.status(400).json({ error: "Invalid Steam app ID." });
    const url = new URL("https://api.steampowered.com/ISteamUserStats/GetPlayerAchievements/v1/");
    url.searchParams.set("key", key);
    url.searchParams.set("steamid", req.steamID);
    url.searchParams.set("appid", appid);
    const schemaURL = new URL("https://api.steampowered.com/ISteamUserStats/GetSchemaForGame/v2/");
    schemaURL.searchParams.set("key", key);
    schemaURL.searchParams.set("appid", appid);
    const [playerResponse, schemaResponse] = await Promise.all([
      fetch(url, { signal: AbortSignal.timeout(15000) }),
      fetch(schemaURL, { signal: AbortSignal.timeout(15000) })
    ]);
    if (!playerResponse.ok) throw new Error("Steam's achievement service is temporarily unavailable.");
    const playerJSON = await playerResponse.json();
    const playerStats = playerJSON?.playerstats || {};
    let schemaByName = new Map();
    if (schemaResponse.ok) {
      const schemaJSON = await schemaResponse.json();
      const definitions = schemaJSON?.game?.availableGameStats?.achievements || [];
      schemaByName = new Map(definitions.map(item => [item.name, item]));
    }
    const achievements = (playerStats.achievements || []).map(item => {
      const definition = schemaByName.get(item.apiname) || {};
      return {
        ...item,
        name: definition.displayName || item.name || item.apiname,
        description: definition.description || item.description || "",
        icon: definition.icon || item.icon || null,
        icongray: definition.icongray || item.icongray || null,
        hidden: definition.hidden ?? false
      };
    });
    res.json({ ...playerStats, achievements });
  } catch (error) {
    res.status(502).json({ error: error.message || "Couldn't load game achievements." });
  }
});

export default router;
