import React from "react";
import {
  AbsoluteFill,
  Img,
  interpolate,
  staticFile,
  useCurrentFrame,
} from "remotion";
import { COLORS, RIVALS, SHADOWS, TIMELINE, VOWELS, easeOutExpo, easeOutQuart } from "../theme";
import { PaperVignetteOverlay, SoftSceneEnvelope } from "../components/SharedVisuals";

// Scene 5: 0:27.5 - 0:35.5 (480 frames @ 60fps = 8.0s -> 120 frames / 2.0s per Rival!)
// Audited per User Feedback & Impeccable (quieter.md + animate.md + craft-floor.md):
// - ZERO jedag-jedug (no beat-zooming BG, no bouncing text, no bouncing voice icons, no squash-stretch, no tilt wobble, no equalizer bars!)
// - ZERO strobe flashes between rivals (smooth 8-frame warm cross-dip)
// - ZERO stacked eyebrow pills or giant watermark numbers
// - Calm, editorial, paper-craft portrait reveal with a single subtle expression change at 1.0s
export const Scene5RivalsSplash: React.FC = () => {
  const frame = useCurrentFrame();

  const perRival = 120; // 2.0 full seconds per character so viewers can comfortably enjoy the art
  const rivalIdx = Math.min(3, Math.floor(frame / perRival));
  const rf = frame % perRival;
  const rival = RIVALS[rivalIdx];

  const charT = easeOutExpo(rf / 24);
  const infoT = easeOutQuart(Math.max(0, rf - 5) / 22);

  // Subtle cross-dip only on internal switches between rivals (smooth & eye-friendly)
  const enterDip =
    rivalIdx > 0
      ? interpolate(rf, [0, 8], [0.68, 0], { extrapolateLeft: "clamp", extrapolateRight: "clamp" })
      : 0;
  const exitDip =
    rivalIdx < 3
      ? interpolate(rf, [perRival - 8, perRival], [0, 0.68], { extrapolateLeft: "clamp", extrapolateRight: "clamp" })
      : 0;
  const internalDip = Math.max(enterDip, exitDip);

  // Expression transition only for revealed Elder Trader; silhouetted rivals stay mysterious dark cutouts
  const altMix = rival.silhouetted
    ? 0
    : interpolate(rf, [56, 66], [0, 1], { extrapolateLeft: "clamp", extrapolateRight: "clamp" });

  // Very gentle, calm forward drift of character (zero shake, zero wobble)
  const gentleFloatY = interpolate(rf, [0, perRival], [0, -6]);

  // Crisp paper-cutout silhouette filter for all rivals except Elder Trader
  const silhouetteFilter = rival.isBoss
    ? "brightness(0) invert(0.08) sepia(0.35) saturate(0.8) drop-shadow(0 0 3px rgba(216, 166, 58, 0.65)) drop-shadow(0 20px 30px rgba(0, 0, 0, 0.62))"
    : "brightness(0) invert(0.10) sepia(0.28) saturate(0.7) drop-shadow(0 0 2px rgba(246, 239, 226, 0.45)) drop-shadow(0 18px 28px rgba(0, 0, 0, 0.52))";

  return (
    <AbsoluteFill
      style={{
        backgroundColor: rival.surface,
        overflow: "hidden",
      }}
    >
      {/* Calm stage background (steady — no beat-pulsing) */}
      <Img
        src={staticFile(rival.bg)}
        style={{
          position: "absolute",
          inset: 0,
          width: "100%",
          height: "100%",
          objectFit: "cover",
          filter: rival.isBoss
            ? "brightness(0.32) saturate(0.85)"
            : "brightness(0.54) saturate(0.88)",
          transform: `scale(${interpolate(rf, [0, perRival], [1.01, 1.035])})`,
        }}
      />

      {/* Editorial angled matte panel on left */}
      <div
        style={{
          position: "absolute",
          top: -80,
          left: -140,
          width: "60%",
          height: "120%",
          backgroundColor: rival.isBoss ? "rgba(16, 27, 23, 0.94)" : "rgba(38, 26, 18, 0.91)",
          transform: "skewX(-10deg)",
          borderRight: `4px solid ${rival.accent}`,
          boxShadow: "12px 0 36px rgba(0, 0, 0, 0.45)",
        }}
      />

      {/* LEFT COLUMN: Clean 3-Point Editorial Hierarchy (No eyebrows, no pill clutter) */}
      <div
        style={{
          position: "absolute",
          left: 112,
          top: 190,
          width: 780,
          display: "flex",
          flexDirection: "column",
          alignItems: "flex-start",
          gap: 28,
          transform: `translateX(${interpolate(infoT, [0, 1], [-26, 0])}px)`,
          opacity: infoT,
        }}
      >
        {/* 1. Name + Inline Role/BPM */}
        <div style={{ display: "flex", flexDirection: "column", gap: 8 }}>
          <div
            style={{
              fontFamily: "CoffeeBrunch, sans-serif",
              fontSize: 116,
              lineHeight: 0.96,
              color: rival.isBoss ? COLORS.highlightGold : COLORS.cream,
              textShadow: SHADOWS.textCrisp,
            }}
          >
            {rival.name}
          </div>
          <div
            style={{
              fontFamily: "Almendra, serif",
              fontSize: 32,
              letterSpacing: 1.5,
              color: rival.isBoss ? COLORS.bossGold : COLORS.sand,
              opacity: 0.92,
            }}
          >
            {rival.role}
          </div>
        </div>

        {/* Hairline divider */}
        <div
          style={{
            width: 140,
            height: 2,
            backgroundColor: rival.accent,
            opacity: 0.75,
          }}
        />

        {/* 2. Voice Keys Required (calm, steady — zero bouncing) */}
        <div style={{ display: "flex", alignItems: "center", gap: 16 }}>
          <span
            style={{
              fontFamily: "Almendra, serif",
              fontSize: 25,
              color: COLORS.sand,
              letterSpacing: 1.2,
              marginRight: 6,
            }}
          >
            Voices
          </span>
          {rival.voices.map((k) => {
            const vObj = VOWELS.find((x) => x.key === k)!;
            return (
              <div
                key={k}
                style={{
                  width: 58,
                  height: 58,
                  borderRadius: "50%",
                  backgroundColor: vObj.color,
                  border: `3px solid ${COLORS.cream}`,
                  boxShadow: SHADOWS.paperSm,
                  display: "flex",
                  alignItems: "center",
                  justifyContent: "center",
                  fontFamily: "CoffeeBrunch, sans-serif",
                  fontSize: 28,
                  color: COLORS.cream,
                }}
              >
                {k}
              </div>
            );
          })}
        </div>

        {/* 3. Barter Reward Strip */}
        <div
          style={{
            marginTop: 10,
            display: "flex",
            alignItems: "center",
            gap: 22,
            padding: "16px 28px",
            backgroundColor: rival.isBoss ? "rgba(216, 166, 58, 0.12)" : "rgba(246, 239, 226, 0.94)",
            border: `2px solid ${rival.isBoss ? COLORS.bossGold : COLORS.umber}`,
            borderRadius: 14,
            boxShadow: SHADOWS.paperMd,
          }}
        >
          <Img
            src={staticFile(rival.rewardImg)}
            style={{
              width: 82,
              height: 82,
              objectFit: "contain",
            }}
          />
          <div>
            <div
              style={{
                fontFamily: "Almendra, serif",
                fontSize: 20,
                letterSpacing: 1.4,
                color: rival.isBoss ? COLORS.sand : COLORS.umber,
              }}
            >
              Barter Reward
            </div>
            <div
              style={{
                fontFamily: "CoffeeBrunch, sans-serif",
                fontSize: 40,
                color: rival.isBoss ? COLORS.highlightGold : COLORS.ink,
                lineHeight: 1.05,
              }}
            >
              {rival.rewardName}
            </div>
          </div>
        </div>
      </div>

      {/* RIGHT COLUMN: Calm, High-Craft Character Portrait (zero jedag-jedug!) */}
      <div
        style={{
          position: "absolute",
          right: 60,
          bottom: -24 + rival.spriteOffsetY,
          width: 880,
          height: 960,
          display: "flex",
          alignItems: "flex-end",
          justifyContent: "center",
          transform: `translateX(${interpolate(charT, [0, 1], [36, 0])}px) translateY(${gentleFloatY}px)`,
          opacity: interpolate(rf, [0, 12], [0, 1], { extrapolateRight: "clamp" }),
        }}
      >
        {/* Base expression (silhouetted for Farmer, Blacksmith, Tribal Leader; full color for Elder Trader) */}
        <Img
          src={staticFile(rival.sprite)}
          style={{
            position: "absolute",
            bottom: 0,
            height: 850 * rival.spriteScale,
            maxWidth: "none",
            objectFit: "contain",
            opacity: 1 - altMix,
            clipPath: rival.id === "farmer" ? "inset(0 0 0 21%)" : undefined,
            filter: rival.silhouetted ? silhouetteFilter : "drop-shadow(0 18px 28px rgba(0, 0, 0, 0.48))",
          }}
        />
        {/* Gentle expression transition at 1.0s (for full-color Elder Trader) */}
        {!rival.silhouetted && (
          <Img
            src={staticFile(rival.altSprite)}
            style={{
              position: "absolute",
              bottom: 0,
              height: 850 * rival.spriteScale,
              maxWidth: "none",
              objectFit: "contain",
              opacity: altMix,
              filter: "drop-shadow(0 18px 28px rgba(0, 0, 0, 0.48))",
            }}
          />
        )}
      </div>

      {/* Subtle rival progress dots at bottom-left (quiet, grounded) */}
      <div
        style={{
          position: "absolute",
          left: 112,
          bottom: 64,
          display: "flex",
          gap: 12,
        }}
      >
        {RIVALS.map((r, i) => (
          <div
            key={r.id}
            style={{
              width: i === rivalIdx ? 36 : 10,
              height: 6,
              borderRadius: 999,
              backgroundColor: i === rivalIdx ? rival.accent : "rgba(246, 239, 226, 0.3)",
            }}
          />
        ))}
      </div>

      {internalDip > 0.01 && (
        <AbsoluteFill style={{ backgroundColor: COLORS.inkDeep, opacity: internalDip, pointerEvents: "none" }} />
      )}
      <PaperVignetteOverlay intensity={0.34} />
      <SoftSceneEnvelope durationInFrames={TIMELINE.s5Dur} fadeInFrames={10} fadeOutFrames={12} />
    </AbsoluteFill>
  );
};
