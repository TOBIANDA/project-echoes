import React from "react";
import {
  AbsoluteFill,
  OffthreadVideo,
  Sequence,
  interpolate,
  staticFile,
  useCurrentFrame,
} from "remotion";
import { COLORS, SHADOWS, TIMELINE, easeOutQuart } from "../theme";
import { PaperVignetteOverlay, SoftSceneEnvelope } from "../components/SharedVisuals";

// Scene 6: 0:35.5 - 0:46.5 (660 frames @ 60fps = 11.0s)
// REAL GAMEPLAY CLIMAX from Agent 3's recording:
// - Top-right badge REMOVED completely
// - Zero artificial screen shake or neon glow borders (the game itself already delivers native red-flash juice!)
// - Zero strobe flashes or dust clutter over gameplay
export const Scene6FinalStandClimax: React.FC = () => {
  const frame = useCurrentFrame();

  const isFinalStandPhase = frame < 505;
  const isVictoryPhase = frame >= 505;

  const captions = [
    { start: 0, end: 390, title: "Final Stand — 95 BPM", detail: "Higher tempo — hold the rhythm to win the trade" },
    { start: 390, end: 505, title: "Final Clash", detail: "Keep the streak alive through the last hold" },
    { start: 505, end: 660, title: "Quick Deal — Rank S", detail: "20,350 Score • 33 Max Combo • 0 Miss" },
  ];

  const active = captions.find((c) => frame >= c.start && frame < c.end) ?? captions[captions.length - 1];
  const lf = frame - active.start;
  const capT = easeOutQuart(lf / 16);

  // Smooth warm cross-dip at internal cut (frame 390)
  const internalCutDip = interpolate(frame, [382, 390, 398], [0, 0.72, 0], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });

  const audioVol = (f: number, total: number) => {
    const fadeIn = interpolate(f, [0, 12], [0, 1], { extrapolateLeft: "clamp", extrapolateRight: "clamp" });
    const fadeOut = interpolate(f, [total - 16, total], [1, 0], { extrapolateLeft: "clamp", extrapolateRight: "clamp" });
    return fadeIn * fadeOut;
  };

  return (
    <AbsoluteFill style={{ backgroundColor: COLORS.inkDeep, overflow: "hidden" }}>
      {/* Subtle tonal backdrop shift (restrained — never neon) */}
      <AbsoluteFill
        style={{
          background: isVictoryPhase
            ? "radial-gradient(ellipse at center, rgba(198, 155, 62, 0.16) 0%, rgba(22, 16, 12, 0.98) 72%)"
            : isFinalStandPhase
            ? "radial-gradient(ellipse at center, rgba(160, 44, 44, 0.20) 0%, rgba(24, 13, 12, 0.98) 72%)"
            : "radial-gradient(ellipse at center, rgba(105, 75, 51, 0.18) 0%, rgba(24, 15, 10, 0.98) 72%)",
        }}
      />

      {/* Quiet, level editorial caption top-left — NOTHING in top-right corner */}
      <div
        style={{
          position: "absolute",
          top: 32,
          left: 132,
          height: 64,
          display: "flex",
          alignItems: "center",
          gap: 20,
          transform: `translateY(${interpolate(capT, [0, 1], [10, 0])}px)`,
          opacity: capT,
          zIndex: 10,
        }}
      >
        <div
          style={{
            fontFamily: "CoffeeBrunch, sans-serif",
            fontSize: 40,
            color: isVictoryPhase ? COLORS.highlightGold : "#F0B6AC",
            letterSpacing: 1,
            textShadow: SHADOWS.textCrisp,
          }}
        >
          {active.title}
        </div>
        <div
          style={{
            width: 6,
            height: 6,
            borderRadius: "50%",
            backgroundColor: isVictoryPhase ? COLORS.highlightGold : COLORS.sand,
            alignSelf: "center",
            opacity: 0.7,
          }}
        />
        <div
          style={{
            fontFamily: "Almendra, serif",
            fontSize: 28,
            color: COLORS.sand,
            letterSpacing: 0.6,
            opacity: 0.92,
          }}
        >
          {active.detail}
        </div>
      </div>

      {/* Rock-Steady 16:9 Gameplay Viewport (1656 x 931) */}
      <div
        style={{
          position: "absolute",
          top: 112,
          left: 132,
          width: 1656,
          height: 931,
          borderRadius: 16,
          overflow: "hidden",
          border: `3px solid ${
            isVictoryPhase
              ? "rgba(243, 211, 107, 0.85)"
              : "rgba(184, 59, 59, 0.72)"
          }`,
          boxShadow: SHADOWS.paperLg,
          backgroundColor: COLORS.inkDeep,
        }}
      >
        {/* 6A: REJECTED! FINAL STAND! */}
        <Sequence from={0} durationInFrames={390}>
          <OffthreadVideo
            src={staticFile("video/clip_s6_finalstand.mp4")}
            volume={(f) => audioVol(f, 390) * 0.98}
            style={{ width: "100%", height: "100%", objectFit: "cover" }}
          />
        </Sequence>

        {/* 6B: Final Combo -> QUICK DEAL! S-RANK! */}
        <Sequence from={390} durationInFrames={270}>
          <OffthreadVideo
            src={staticFile("video/clip_s6_victory.mp4")}
            volume={(f) => audioVol(f, 270) * 0.98}
            style={{ width: "100%", height: "100%", objectFit: "cover" }}
          />
        </Sequence>

        {internalCutDip > 0.01 && (
          <AbsoluteFill style={{ backgroundColor: COLORS.inkDeep, opacity: internalCutDip, pointerEvents: "none" }} />
        )}
      </div>

      <PaperVignetteOverlay intensity={0.24} />
      <SoftSceneEnvelope durationInFrames={TIMELINE.s6Dur} fadeInFrames={10} fadeOutFrames={14} />
    </AbsoluteFill>
  );
};
