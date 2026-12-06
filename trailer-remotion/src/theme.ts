// Project: Echoes (PROJEKT: EKHOS) — Refined Editorial Color Tokens & Timing
// Audited with Impeccable v4.5.2 (craft-floor, quieter, animate) + Project_Echoes_Color_Palette.pdf

export const FPS = 60;
export const WIDTH = 1920;
export const HEIGHT = 1080;

export const COLORS = {
  cream: "#F6EFE2",
  sand: "#EDE4D3",
  parchment: "#E4D7C0",
  umber: "#694B33",
  ink: "#3B281E",
  inkDeep: "#241812",
  primaryOrange: "#DF6B35",
  primaryOrangeSoft: "#D56736",
  secondaryTeal: "#2F5D62",
  bossObsidian: "#101B17",
  bossGold: "#D8A63A",
  highlightGold: "#F3D36B", // softened from raw neon #FFE066 per quieter.md
  alertRed: "#B83B3B",
  dealGreen: "#528E5E",

  // 4 Vowel Colors (synced with game voice-emblem palette)
  vowelA: "#8A8A45", // Olive — AA
  vowelS: "#7F8FA2", // Slate Blue — UU
  vowelD: "#A34735", // Terracotta — II
  vowelF: "#C99212", // Warm Ochre — OO
} as const;

// Soft layered paper elevation (replaces neobrutalist hard block shadows per craft-floor.md)
export const SHADOWS = {
  paperSm: "0 4px 12px rgba(28, 17, 10, 0.22), 0 1px 3px rgba(28, 17, 10, 0.16)",
  paperMd: "0 10px 26px rgba(24, 14, 8, 0.30), 0 3px 8px rgba(24, 14, 8, 0.18)",
  paperLg: "0 18px 42px rgba(18, 10, 6, 0.42), 0 4px 12px rgba(18, 10, 6, 0.22)",
  textCrisp: "0 3px 14px rgba(20, 12, 6, 0.55)",
} as const;

export const VOWELS = [
  { key: "A", vowel: "AA", color: COLORS.vowelA, note: "C4", audio: "audio/player_A.wav" },
  { key: "S", vowel: "UU", color: COLORS.vowelS, note: "E4", audio: "audio/farmer_S.wav" },
  { key: "D", vowel: "II", color: COLORS.vowelD, note: "G4", audio: "audio/blacksmith_D.wav" },
  { key: "F", vowel: "OO", color: COLORS.vowelF, note: "A4", audio: "audio/tribal_leader_F.wav" },
] as const;

export const BARTER_CHAIN = [
  { name: "Tarp Cloth", img: "img/item_tarp.png", step: "Start" },
  { name: "Hoe", img: "img/item_hoe.png", step: "Elder Trader" },
  { name: "Hammer", img: "img/item_hammer.png", step: "Farmer" },
  { name: "Tribal Staff", img: "img/item_staff.png", step: "Blacksmith" },
  { name: "The First Voice", img: "img/item_cassette.png", step: "Final Artifact" },
] as const;

export const RIVALS = [
  {
    id: "elder_trader",
    name: "Elder Trader",
    role: "Wasteland Bargainer • 85 BPM",
    voices: ["A"],
    bg: "img/bg_1.jpg",
    sprite: "img/npc_elder_normal.png",
    altSprite: "img/npc_elder_happy.png",
    rewardImg: "img/item_hoe.png",
    rewardName: "Hoe",
    accent: "#8A8A45",
    surface: "#2E261C",
    audio: "audio/elder_trader_A.wav",
    isBoss: false,
    silhouetted: false,
    spriteScale: 0.96,
    spriteOffsetY: 20,
  },
  {
    id: "farmer",
    name: "Farmer",
    role: "Dry Fields Groove • 95 BPM",
    voices: ["A", "S"],
    bg: "img/bg_2.jpg",
    sprite: "img/npc_farmer_normal.png",
    altSprite: "img/npc_farmer_happy.png",
    rewardImg: "img/item_hammer.png",
    rewardName: "Hammer",
    accent: "#528E5E",
    surface: "#232B24",
    audio: "audio/farmer_S.wav",
    isBoss: false,
    silhouetted: true,
    spriteScale: 1.056,
    spriteOffsetY: 36,
  },
  {
    id: "blacksmith",
    name: "Blacksmith",
    role: "Syncopated Forge • 110 BPM",
    voices: ["A", "S", "D"],
    bg: "img/bg_3.jpg",
    sprite: "img/npc_blacksmith_normal.png",
    altSprite: "img/npc_blacksmith_happy.png",
    rewardImg: "img/item_staff.png",
    rewardName: "Tribal Staff",
    accent: "#A34735",
    surface: "#2D1E1A",
    audio: "audio/blacksmith_D.wav",
    isBoss: false,
    silhouetted: true,
    spriteScale: 0.98,
    spriteOffsetY: 24,
  },
  {
    id: "tribal_leader",
    name: "Tribal Leader",
    role: "Final Boss • 120 BPM",
    voices: ["A", "S", "D", "F"],
    bg: "img/bg_4.jpg",
    sprite: "img/npc_leader_normal.png",
    altSprite: "img/npc_leader_angry.png",
    rewardImg: "img/item_cassette.png",
    rewardName: "The First Voice",
    accent: "#D8A63A",
    surface: "#101B17",
    audio: "audio/tribal_leader_F.wav",
    isBoss: true,
    silhouetted: true,
    spriteScale: 1.1,
    spriteOffsetY: 16,
  },
] as const;

// Smooth exponential ease-out helper (0..1) — zero bounce, per impeccable/animate.md & quieter.md
export function easeOutQuart(t: number): number {
  const x = Math.max(0, Math.min(1, t));
  return 1 - Math.pow(1 - x, 4);
}

export function easeOutExpo(t: number): number {
  const x = Math.max(0, Math.min(1, t));
  return x === 1 ? 1 : 1 - Math.pow(2, -10 * x);
}

// Timeline Layout (51.5 seconds = 3090 frames @ 60fps — generous reading comfort)
export const TIMELINE = {
  s1Start: 0,
  s1Dur: 270,     // 0:00.0 - 0:04.5 (Cold Open: 3x 1.05s steady titles + 1.35s logo reveal)

  s2Start: 270,
  s2Dur: 300,     // 0:04.5 - 0:09.5 (World & 4-Panel Comic Intro — 5.0s)

  s3Start: 570,
  s3Dur: 660,     // 0:09.5 - 0:20.5 (Real Gameplay Act 1: Marketplace + Call & Response — 11.0s)

  s4Start: 1230,
  s4Dur: 420,     // 0:20.5 - 0:27.5 (4 Primitive Voices 3.5s + 5-Item Barter Progression 3.5s)

  s5Start: 1650,
  s5Dur: 480,     // 0:27.5 - 0:35.5 (Meet the 4 Rivals: 2.0s each — calm, dignified editorial showcase!)

  s6Start: 2130,
  s6Dur: 660,     // 0:35.5 - 0:46.5 (Real Gameplay Climax: Final Stand Twist + Quick Deal S-Rank — 11.0s)

  s7Start: 2790,
  s7Dur: 300,     // 0:46.5 - 0:51.5 (End Slate & CTA — 5.0s)

  totalFrames: 3090,
} as const;
