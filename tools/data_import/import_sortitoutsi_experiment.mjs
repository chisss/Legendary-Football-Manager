import fs from "node:fs";
import https from "node:https";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const sourceFiles = [
  "tools/data_import/cache/sortitoutsi-bayern.json",
  "tools/data_import/cache/sortitoutsi-real.json",
  "tools/data_import/cache/sortitoutsi-psg.json",
  "tools/data_import/cache/sortitoutsi-mancity.json",
];

const clubMeta = {
  fc_bayern_munchen: {
    id: "club_fc_bayern_munchen",
    name: "FC Bayern München",
    short_name: "Bayern",
    city: "Munich",
    country: "Germany",
    stadium_name: "Allianz Arena",
    reputation: 94,
    budget: 170000000,
    wage_budget: 6500000,
  },
  real_madrid: {
    id: "club_real_madrid",
    name: "Real Madrid C.F.",
    short_name: "Real Madrid",
    city: "Madrid",
    country: "Spain",
    stadium_name: "Santiago Bernabéu",
    reputation: 98,
    budget: 240000000,
    wage_budget: 7200000,
  },
  paris_saint_germain: {
    id: "club_paris_saint_germain",
    name: "Paris Saint-Germain",
    short_name: "PSG",
    city: "Paris",
    country: "France",
    stadium_name: "Parc des Princes",
    stadium_asset_extension: "jpg",
    reputation: 92,
    budget: 190000000,
    wage_budget: 6900000,
  },
  manchester_city: {
    id: "club_manchester_city",
    name: "Manchester City",
    short_name: "Man City",
    city: "Manchester",
    country: "England",
    stadium_name: "Etihad Stadium",
    reputation: 96,
    budget: 230000000,
    wage_budget: 7100000,
  },
};

const positionWeights = {
  GK: { passing: -8, first_touch: -5, dribbling: -25, finishing: -35, long_shots: -28, crossing: -25, tackling: -15, marking: -10, heading: -5, set_pieces: -15, pace: -12, acceleration: -12, stamina: -5, strength: 4, agility: 6, balance: 4, jumping: 12, decision: 12, vision: 0, composure: 14, off_ball: -25, teamwork: 6, aggression: -10, positioning: 18, concentration: 18, bravery: 8, work_rate: -2 },
  DC: { passing: -2, first_touch: -4, dribbling: -12, finishing: -20, long_shots: -15, crossing: -16, tackling: 16, marking: 18, heading: 18, set_pieces: -8, pace: 2, acceleration: 0, stamina: 6, strength: 16, agility: -2, balance: 8, jumping: 16, decision: 8, vision: -5, composure: 8, off_ball: -12, teamwork: 8, aggression: 8, positioning: 18, concentration: 14, bravery: 14, work_rate: 8 },
  DR: { passing: 0, first_touch: 0, dribbling: 5, finishing: -18, long_shots: -14, crossing: 16, tackling: 12, marking: 12, heading: 0, set_pieces: -6, pace: 14, acceleration: 12, stamina: 16, strength: 2, agility: 8, balance: 6, jumping: 0, decision: 4, vision: 0, composure: 2, off_ball: 8, teamwork: 8, aggression: 4, positioning: 10, concentration: 8, bravery: 6, work_rate: 16 },
  DL: { passing: 0, first_touch: 0, dribbling: 5, finishing: -18, long_shots: -14, crossing: 16, tackling: 12, marking: 12, heading: 0, set_pieces: -6, pace: 14, acceleration: 12, stamina: 16, strength: 2, agility: 8, balance: 6, jumping: 0, decision: 4, vision: 0, composure: 2, off_ball: 8, teamwork: 8, aggression: 4, positioning: 10, concentration: 8, bravery: 6, work_rate: 16 },
  DM: { passing: 8, first_touch: 4, dribbling: -2, finishing: -16, long_shots: 0, crossing: -10, tackling: 14, marking: 12, heading: 4, set_pieces: -2, pace: 0, acceleration: 0, stamina: 14, strength: 8, agility: 0, balance: 8, jumping: 2, decision: 12, vision: 8, composure: 10, off_ball: 0, teamwork: 14, aggression: 8, positioning: 14, concentration: 12, bravery: 8, work_rate: 14 },
  MC: { passing: 14, first_touch: 10, dribbling: 5, finishing: -6, long_shots: 6, crossing: -2, tackling: 4, marking: 2, heading: -4, set_pieces: 4, pace: 0, acceleration: 2, stamina: 12, strength: 0, agility: 4, balance: 6, jumping: -4, decision: 14, vision: 14, composure: 10, off_ball: 8, teamwork: 14, aggression: 0, positioning: 6, concentration: 10, bravery: 2, work_rate: 12 },
  AMC: { passing: 14, first_touch: 14, dribbling: 14, finishing: 8, long_shots: 10, crossing: 2, tackling: -12, marking: -14, heading: -8, set_pieces: 8, pace: 6, acceleration: 8, stamina: 4, strength: -6, agility: 14, balance: 10, jumping: -8, decision: 12, vision: 16, composure: 10, off_ball: 14, teamwork: 6, aggression: -8, positioning: -6, concentration: 4, bravery: -4, work_rate: 2 },
  AMR: { passing: 8, first_touch: 12, dribbling: 16, finishing: 8, long_shots: 8, crossing: 12, tackling: -14, marking: -16, heading: -10, set_pieces: 4, pace: 16, acceleration: 16, stamina: 6, strength: -8, agility: 16, balance: 10, jumping: -8, decision: 8, vision: 10, composure: 8, off_ball: 14, teamwork: 4, aggression: -8, positioning: -8, concentration: 2, bravery: -6, work_rate: 4 },
  AML: { passing: 8, first_touch: 12, dribbling: 16, finishing: 8, long_shots: 8, crossing: 12, tackling: -14, marking: -16, heading: -10, set_pieces: 4, pace: 16, acceleration: 16, stamina: 6, strength: -8, agility: 16, balance: 10, jumping: -8, decision: 8, vision: 10, composure: 8, off_ball: 14, teamwork: 4, aggression: -8, positioning: -8, concentration: 2, bravery: -6, work_rate: 4 },
  ST: { passing: -2, first_touch: 8, dribbling: 6, finishing: 18, long_shots: 8, crossing: -12, tackling: -20, marking: -20, heading: 12, set_pieces: -2, pace: 10, acceleration: 10, stamina: 4, strength: 8, agility: 8, balance: 10, jumping: 10, decision: 8, vision: 0, composure: 16, off_ball: 18, teamwork: 0, aggression: 4, positioning: -8, concentration: 6, bravery: 8, work_rate: 4 },
};

const defaultAttributes = Object.keys(positionWeights.MC).reduce((acc, key) => {
  acc[key] = 62;
  return acc;
}, {});

function readSource(file) {
  return JSON.parse(fs.readFileSync(path.join(root, file), "utf8"));
}

function slugify(value) {
  return value.normalize("NFKD").replace(/[\u0300-\u036f]/g, "").toLowerCase().replace(/[^a-z0-9]+/g, "_").replace(/^_+|_+$/g, "");
}

function pickStadiumUrl(team) {
  const stadiumImage = [...team.images].reverse().find((image) => image.width >= 700 && /\.(jpg|jpeg|png|webp)/i.test(image.src));
  return stadiumImage ? stadiumImage.src : team.logo_url;
}

function clamp(value, min = 1, max = 100) {
  return Math.max(min, Math.min(max, Math.round(value)));
}

function parsePositions(fmPosition) {
  const positions = new Set();
  if (/\bGK\b/.test(fmPosition)) positions.add("GK");
  if (/D\/WB\/AM\s*R|D\/WB\s*R|D\s*R\b|D\s*RC|D\s*RLC|\bWB[\/\w\s]*R|\bM R\b/.test(fmPosition)) positions.add("DR");
  if (/D\/WB\/AM\s*L|D\/WB\s*L|D\s*L\b|D\s*LC|D\s*RLC|\bWB[\/\w\s]*L|\bM L\b/.test(fmPosition)) positions.add("DL");
  if (/D\s*C|D\s*RLC|D\s*LC|D\s*RC/.test(fmPosition)) positions.add("DC");
  if (/\bDM\b/.test(fmPosition)) positions.add("DM");
  if (/\bAM C\b|\bAM LC\b|\bAM RC\b|\bAM RLC\b/.test(fmPosition)) positions.add("AMC");
  if (/\bAM R\b|\bAM RL\b|\bAM RC\b|\bAM RLC\b/.test(fmPosition)) positions.add("AMR");
  if (/\bAM L\b|\bAM RL\b|\bAM LC\b|\bAM RLC\b/.test(fmPosition)) positions.add("AML");
  if (/\bF C\b|\bST\b/.test(fmPosition)) positions.add("ST");
  if ((positions.has("AMC") || positions.has("AMR") || positions.has("AML")) && !positions.has("MC")) positions.add("MC");
  if (positions.size === 0) positions.add("MC");
  return [...positions];
}

function primaryPosition(positions, fmPosition = "") {
  if (positions.includes("GK")) return "GK";
  if (/\bST\b|\bF C\b/.test(fmPosition) && positions.includes("ST")) return "ST";
  if (/D\/WB\/AM\s*L|D\/WB\s*L|D\s*L\b|\bWB[\/\w\s]*L/.test(fmPosition) && positions.includes("DL")) return "DL";
  if (/D\/WB\/AM\s*R|D\/WB\s*R|D\s*R\b|\bWB[\/\w\s]*R/.test(fmPosition) && positions.includes("DR")) return "DR";
  if (/D\s*C|D\s*RLC|D\s*LC|D\s*RC/.test(fmPosition) && positions.includes("DC")) return "DC";
  if (/\bDM\b/.test(fmPosition) && positions.includes("DM")) return "DM";
  if (/\bAM RLC\b/.test(fmPosition) && positions.includes("AMC")) return "AMC";
  if (/\bAM R\b|\bAM RC\b/.test(fmPosition) && positions.includes("AMR")) return "AMR";
  if (/\bAM L\b|\bAM LC\b|\bAM RL\b/.test(fmPosition) && positions.includes("AML")) return "AML";
  if (/\bAM C\b|\bAM LC\b|\bAM RC\b|\bAM RLC\b/.test(fmPosition) && positions.includes("AMC")) return "AMC";
  const order = ["ST", "AMR", "AML", "AMC", "MC", "DM", "DR", "DL", "DC"];
  return order.find((position) => positions.includes(position)) || positions[0];
}

function buildAttributes(position, index, teamRep, age) {
  const weight = positionWeights[position] || positionWeights.MC;
  const base = 48 + teamRep * 0.28 + Math.max(0, 12 - index) * 0.8 - Math.max(0, age - 32) * 0.8;
  const attributes = {};
  for (const key of Object.keys(defaultAttributes)) {
    attributes[key] = clamp(base + (weight[key] || 0), 5, 96);
  }
  return attributes;
}

function buildPreferences(position, attributes) {
  return {
    forward_runs: clamp(position === "ST" || position.startsWith("AM") ? 74 : position === "DR" || position === "DL" ? 62 : 38),
    drop_deep: clamp(position === "DM" || position === "MC" ? 58 : position === "ST" ? 28 : 42),
    inside_cut: clamp(position === "AMR" || position === "AML" || position === "AMC" ? 70 : 28),
    byline_runs: clamp(position === "DR" || position === "DL" || position === "AMR" || position === "AML" ? 58 : 18),
    short_passing: clamp(attributes.passing + 2),
    risky_passing: clamp(attributes.vision),
    long_shots: clamp(attributes.long_shots),
    pressing_willingness: clamp((attributes.work_rate + attributes.stamina) / 2),
    defensive_discipline: clamp((attributes.positioning + attributes.concentration) / 2),
    risk_taking: clamp((attributes.vision + attributes.dribbling) / 2),
    tempo_preference: clamp((attributes.pace + attributes.decision) / 2),
    freedom_need: clamp((attributes.vision + attributes.dribbling + attributes.first_touch) / 3),
  };
}

function buildPlayer(raw, team, index) {
  const meta = clubMeta[team.id];
  const positions = parsePositions(raw.fm_position);
  const position = primaryPosition(positions, raw.fm_position);
  const playerId = `player_${team.id}_${raw.sortitoutsi_id || slugify(raw.name)}`;
  const attributes = buildAttributes(position, index, meta.reputation, raw.age);
  const potential = clamp(58 + meta.reputation * 0.22 + Math.max(0, 24 - raw.age) * 1.5 + Math.max(0, 12 - index), 45, 98);
  return {
    id: playerId,
    name: raw.name,
    club_id: meta.id,
    position,
    positions,
    age: raw.age,
    current_ability: clamp(48 + meta.reputation * 0.28 + Math.max(0, 14 - index), 40, 96),
    potential: Math.max(potential, clamp(48 + meta.reputation * 0.24)),
    nationality: raw.nationality,
    fm_position: raw.fm_position,
    contract_until: raw.contract_until,
    market_value: raw.value || raw.transfer_value,
    wage: raw.wage,
    attributes,
    preferences: buildPreferences(position, attributes),
    condition: { fitness: 100, morale: 65, injury_days: 0 },
    assets: {
      portrait: `res://resources/images/players/${meta.id}/${playerId}.webp`,
      source_url: raw.portrait_url,
    },
    source: {
      provider: "sortitoutsi",
      page_url: raw.person_url,
      person_id: raw.sortitoutsi_id,
      captured_at: new Date().toISOString().slice(0, 10),
    },
  };
}

function writeJson(relativePath, payload) {
  const filePath = path.join(root, relativePath);
  fs.mkdirSync(path.dirname(filePath), { recursive: true });
  fs.writeFileSync(filePath, `${JSON.stringify(payload, null, 2)}\n`);
}

function detectImageExtension(buffer) {
  if (buffer.subarray(0, 4).toString("ascii") === "RIFF" && buffer.subarray(8, 12).toString("ascii") === "WEBP") return "webp";
  if (buffer[0] === 0xff && buffer[1] === 0xd8 && buffer[2] === 0xff) return "jpg";
  if (buffer.subarray(0, 8).equals(Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]))) return "png";
  return "";
}

function download(url, destination) {
  return new Promise((resolve, reject) => {
    fs.mkdirSync(path.dirname(destination), { recursive: true });
    const request = https.get(url, {
      headers: {
        "User-Agent": "Mozilla/5.0",
        "Accept": "image/avif,image/webp,image/apng,image/svg+xml,image/*,*/*;q=0.8",
        "Referer": "https://sortitoutsi.net/",
      },
    }, (response) => {
      if ([301, 302, 303, 307, 308].includes(response.statusCode) && response.headers.location) {
        response.resume();
        download(new URL(response.headers.location, url).toString(), destination).then(resolve, reject);
        return;
      }
      if (response.statusCode !== 200) {
        response.resume();
        reject(new Error(`HTTP ${response.statusCode}: ${url}`));
        return;
      }
      const chunks = [];
      response.on("data", (chunk) => chunks.push(chunk));
      response.on("end", () => {
        const buffer = Buffer.concat(chunks);
        if (buffer.length <= 43) {
          reject(new Error(`Image download too small: ${url}`));
          return;
        }
        const actualExtension = detectImageExtension(buffer);
        const expectedExtension = path.extname(destination).slice(1).toLowerCase().replace("jpeg", "jpg");
        if (!actualExtension || actualExtension !== expectedExtension) {
          reject(new Error(`Image format mismatch: expected .${expectedExtension}, got .${actualExtension || "unknown"} from ${url}`));
          return;
        }
        fs.writeFileSync(destination, buffer);
        resolve();
      });
    });
    request.on("error", reject);
  });
}

const sources = sourceFiles.map(readSource);
const clubs = [];
const players = [];
const assetSources = [];
const downloads = [];

for (const team of sources) {
  const meta = clubMeta[team.id];
  const stadiumUrl = pickStadiumUrl(team);
  const stadiumExtension = meta.stadium_asset_extension || "webp";
  const club = {
    id: meta.id,
    name: meta.name,
    short_name: meta.short_name,
    city: meta.city,
    country: meta.country,
    reputation: meta.reputation,
    budget: meta.budget,
    wage_budget: meta.wage_budget,
    stadium: {
      name: meta.stadium_name,
      capacity: 60000,
    },
    assets: {
      logo: `res://resources/images/clubs/${meta.id}/logo.webp`,
      stadium: `res://resources/images/clubs/${meta.id}/stadium.${stadiumExtension}`,
      source_logo_url: team.logo_url,
      source_stadium_url: stadiumUrl,
    },
    source: {
      provider: "sortitoutsi",
      page_url: team.url,
      team_id: team.sortId,
      captured_at: new Date().toISOString().slice(0, 10),
    },
  };
  clubs.push(club);
  downloads.push([team.logo_url, path.join(root, "resources/images/clubs", meta.id, "logo.webp")]);
  downloads.push([stadiumUrl, path.join(root, "resources/images/clubs", meta.id, `stadium.${stadiumExtension}`)]);
  assetSources.push({ id: meta.id, type: "club", page_url: team.url, logo_url: team.logo_url, stadium_url: stadiumUrl });

  team.players.forEach((rawPlayer, index) => {
    const player = buildPlayer(rawPlayer, team, index);
    players.push(player);
    downloads.push([rawPlayer.portrait_url, path.join(root, player.assets.portrait.replace("res://", ""))]);
    assetSources.push({ id: player.id, type: "player", page_url: rawPlayer.person_url, portrait_url: rawPlayer.portrait_url });
  });
}

writeJson("data/clubs/clubs.json", { schema_version: 1, items: clubs });
writeJson("data/players/players.json", { schema_version: 1, items: players });
writeJson("data/leagues/leagues.json", {
  schema_version: 1,
  items: [{
    id: "league_elite_experiment",
    name: "Elite Experiment League",
    club_ids: clubs.map((club) => club.id),
    points_for_win: 3,
    points_for_draw: 1,
    points_for_loss: 0,
  }],
});
writeJson("resources/asset_sources/sortitoutsi_fm26.json", {
  schema_version: 1,
  source: "https://sortitoutsi.net/football-manager-2026",
  captured_at: new Date().toISOString().slice(0, 10),
  notes: "Experimental local references for development. Check source licensing before redistribution.",
  items: assetSources,
});

let downloaded = 0;
for (const [url, destination] of downloads) {
  if (!url) continue;
  await download(url, destination);
  downloaded += 1;
}

console.log(`Imported ${clubs.length} clubs, ${players.length} players, ${downloaded} assets.`);
