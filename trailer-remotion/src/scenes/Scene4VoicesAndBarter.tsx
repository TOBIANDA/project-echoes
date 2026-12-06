import React from "react";
import {
  AbsoluteFill,
  Img,
  interpolate,
  staticFile,
  useCurrentFrame,
} from "remotion";
import { BARTER_CHAIN, COLORS, SHADOWS, TIMELINE, VOWELS, easeOutExpo, easeOutQuart } from "../theme";
import {
  PaperVignetteOverlay,
  ProgressionArrow,
  SoftSceneEnvelope,
  VowelBadge,
} from "../components/SharedVisuals";

// Scene 4: 0:20.5 - 0:27.5 (420 frames @ 60fps = 7.0s)
// Part A (0 - 210f = 3.5s): Four Primitive Voices + smooth Haggle Bar
// Part B (210 - 420f = 3.5s): Unified Parchment Barter Progression Strip (replaces identical bento cards!)
// Audited: Zero eyebrows, zero equalizer bars, zero bouncy crowd, zero neon glows, crisp SVG arrows
export const Scene4VoicesAndBarter: React.FC = () => {
  const frame = useCurrentFrame();
  const isPartB = frame >= 210;
  const lf = isPartB ? frame - 210 : frame;

  const titleT = easeOutQuart(lf / 18);

  // Soft crossfade between Part A and Part B
  const midDip = interpolate(frame, [200, 210, 220], [0, 0.78, 0], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });

  // Smooth Haggle Bar pin moving cleanly toward DEAL as each vowel plays (30, 72, 114, 156)
  const pinProgress = interpolate(frame, [30, 72, 114, 156, 195], [0.28, 0.43, 0.56, 0.69, 0.76], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });

  return (
    <AbsoluteFill style={{ backgroundColor: COLORS.inkDeep, overflow: "hidden" }}>
      {/* Warm atmospheric desert backdrop (steady — no beat-zooming) */}
      <Img
        src={staticFile(isPartB ? "img/bg_3.jpg" : "img/bg_2.jpg")}
        style={{
          position: "absolute",
          inset: 0,
          width: "100%",
          height: "100%",
          objectFit: "cover",
          filter: "brightness(0.52) saturate(0.88)",
        }}
      />

      {/* Quiet grounded marketplace silhouette layer (steady, grounded) */}
      <Img
        src={staticFile("img/crowd-back.png")}
        style={{
          position: "absolute",
          bottom: -55,
          left: 0,
          width: "100%",
          opacity: 0.34,
        }}
      />

      {!isPartB ? (
        /* PART A: FOUR PRIMITIVE VOICES */
        <AbsoluteFill
          style={{
            display: "flex",
            flexDirection: "column",
            alignItems: "center",
            justifyContent: "center",
            gap: 54,
          }}
        >
          {/* Clean heading without eyebrow clutter */}
          <div
            style={{
              display: "flex",
              flexDirection: "column",
              alignItems: "center",
              gap: 10,
              transform: `translateY(${interpolate(titleT, [0, 1], [14, 0])}px)`,
              opacity: titleT,
            }}
          >
            <div
              style={{
                fontFamily: "CoffeeBrunch, sans-serif",
                fontSize: 88,
                color: COLORS.cream,
                letterSpacing: 1.5,
                textShadow: SHADOWS.textCrisp,
              }}
            >
              Unlock Four Primitive Voices
            </div>
            <div
              style={{
                fontFamily: "Almendra, serif",
                fontSize: 30,
                color: COLORS.sand,
                letterSpacing: 1,
                opacity: 0.9,
              }}
            >
              One-hand keyboard rhythm — each barter unlocks a new vowel
            </div>
          </div>

          {/* 4 Vowel Medallions entering smoothly on musical cues (30, 72, 114, 156) */}
          <div style={{ display: "flex", gap: 68, alignItems: "center" }}>
            {VOWELS.map((v, idx) => {
              const hitFrame = 30 + idx * 42;
              const vf = frame - hitFrame;
              const enterT = easeOutExpo(Math.max(0, vf) / 22);
              const emphasis = vf >= 0 && vf < 26 ? 1 - vf / 26 : 0;

              return (
                <div
                  key={v.key}
                  style={{
                    display: "flex",
                    flexDirection: "column",
                    alignItems: "center",
                    gap: 16,
                    transform: `translateY(${interpolate(enterT, [0, 1], [22, 0])}px)`,
                    opacity: vf < 0 ? 0.18 : interpolate(vf, [0, 10], [0.25, 1], { extrapolateRight: "clamp" }),
                  }}
                >
                  <VowelBadge
                    keyChar={v.key}
                    vowel={v.vowel}
                    color={v.color}
                    size={182}
                    emphasis={emphasis}
                  />
                  <div
                    style={{
                      fontFamily: "Almendra, serif",
                      fontSize: 24,
                      color: COLORS.cream,
                      letterSpacing: 1.5,
                      textShadow: SHADOWS.textCrisp,
                    }}
                  >
                    Key [{v.key}] • {v.note}
                  </div>
                </div>
              );
            })}
          </div>

          {/* Authentic Haggle Bar */}
          <div
            style={{
              display: "flex",
              flexDirection: "column",
              alignItems: "center",
              gap: 12,
              opacity: easeOutQuart(Math.max(0, frame - 18) / 22),
            }}
          >
            <div
              style={{
                fontFamily: "Almendra, serif",
                fontSize: 24,
                color: COLORS.sand,
                letterSpacing: 1.5,
                opacity: 0.92,
              }}
            >
              Chain Perfect streaks to tip the Haggle Bar
            </div>
            <div style={{ position: "relative", width: 880, height: 52 }}>
              <Img
                src={staticFile("img/dealing_bar.png")}
                style={{
                  width: "100%",
                  height: "100%",
                  objectFit: "contain",
                  filter: "drop-shadow(0 6px 14px rgba(0,0,0,0.35))",
                }}
              />
              <div
                style={{
                  position: "absolute",
                  top: -6,
                  left: `${pinProgress * 100}%`,
                  transform: "translateX(-50%)",
                  width: 34,
                  height: 64,
                  borderRadius: 9,
                  backgroundColor: COLORS.highlightGold,
                  border: `3px solid ${COLORS.ink}`,
                  boxShadow: SHADOWS.paperSm,
                }}
              />
            </div>
          </div>
        </AbsoluteFill>
      ) : (
        /* PART B: UNIFIED PARCHMENT BARTER PROGRESSION (Zero repetitive bento cards!) */
        <AbsoluteFill
          style={{
            display: "flex",
            flexDirection: "column",
            alignItems: "center",
            justifyContent: "center",
            gap: 52,
          }}
        >
          <div
            style={{
              display: "flex",
              flexDirection: "column",
              alignItems: "center",
              gap: 10,
              transform: `translateY(${interpolate(titleT, [0, 1], [14, 0])}px)`,
              opacity: titleT,
            }}
          >
            <div
              style={{
                fontFamily: "CoffeeBrunch, sans-serif",
                fontSize: 88,
                color: COLORS.cream,
                letterSpacing: 1.5,
                textShadow: SHADOWS.textCrisp,
              }}
            >
              Trade Up to The First Voice
            </div>
            <div
              style={{
                fontFamily: "Almendra, serif",
                fontSize: 30,
                color: COLORS.sand,
                letterSpacing: 1,
                opacity: 0.9,
              }}
            >
              No currency — every victory upgrades your only bargaining chip
            </div>
          </div>

          {/* Unified Horizontal Parchment Progression Strip */}
          <div
            style={{
              display: "flex",
              alignItems: "center",
              gap: 24,
              padding: "36px 48px",
              borderRadius: 16,
              backgroundColor: "rgba(246, 239, 226, 0.95)",
              border: `3px solid ${COLORS.umber}`,
              boxShadow: SHADOWS.paperLg,
            }}
          >
            {BARTER_CHAIN.map((item, idx) => {
              const itemStart = 12 + idx * 22;
              const tf = Math.max(0, lf - itemStart);
              const t = easeOutQuart(tf / 18);
              const isFinal = idx === 4;

              return (
                <React.Fragment key={item.name}>
                  <div
                    style={{
                      display: "flex",
                      flexDirection: "column",
                      alignItems: "center",
                      gap: 12,
                      padding: isFinal ? "22px 30px" : "12px 14px",
                      borderRadius: 14,
                      backgroundColor: isFinal ? COLORS.bossObsidian : "transparent",
                      border: isFinal ? `3px solid ${COLORS.bossGold}` : "none",
                      boxShadow: isFinal ? SHADOWS.paperMd : "none",
                      width: isFinal ? 275 : 210,
                      opacity: lf < itemStart ? 0 : t,
                      transform: `translateY(${interpolate(t, [0, 1], [16, 0])}px)`,
                    }}
                  >
                    <Img
                      src={staticFile(item.img)}
                      style={{
                        width: isFinal ? 168 : 138,
                        height: isFinal ? 168 : 138,
                        objectFit: "contain",
                        filter: "drop-shadow(0 8px 12px rgba(28, 17, 10, 0.25))",
                      }}
                    />
                    <div
                      style={{
                        fontFamily: "CoffeeBrunch, sans-serif",
                        fontSize: isFinal ? 30 : 27,
                        color: isFinal ? COLORS.highlightGold : COLORS.ink,
                        textAlign: "center",
                        lineHeight: 1.05,
                      }}
                    >
                      {item.name}
                    </div>
                    <div
                      style={{
                        fontFamily: "Almendra, serif",
                        fontSize: 20,
                        color: isFinal ? COLORS.sand : COLORS.umber,
                        letterSpacing: 0.8,
                      }}
                    >
                      {item.step}
                    </div>
                  </div>

                  {idx < 4 && (
                    <ProgressionArrow
                      opacity={lf >= itemStart + 10 ? easeOutQuart((lf - itemStart - 10) / 12) : 0}
                      color={COLORS.umber}
                    />
                  )}
                </React.Fragment>
              );
            })}
          </div>
        </AbsoluteFill>
      )}

      {midDip > 0.01 && (
        <AbsoluteFill style={{ backgroundColor: COLORS.inkDeep, opacity: midDip, pointerEvents: "none" }} />
      )}
      <PaperVignetteOverlay intensity={0.38} />
      <SoftSceneEnvelope durationInFrames={TIMELINE.s4Dur} fadeInFrames={10} fadeOutFrames={12} />
    </AbsoluteFill>
  );
};
