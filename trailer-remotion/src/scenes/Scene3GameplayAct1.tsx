import React from "react";
import {
  AbsoluteFill,
  Img,
  OffthreadVideo,
  Sequence,
  interpolate,
  staticFile,
  useCurrentFrame,
} from "remotion";
import { COLORS, SHADOWS, TIMELINE, easeOutQuart } from "../theme";
import { PaperVignetteOverlay, SoftSceneEnvelope } from "../components/SharedVisuals";

// Scene 3: 0:09.5 - 0:20.5 (660 frames @ 60fps = 11.0s)
// REAL GAMEPLAY ACT 1 from Agent 3's recording
// Audited:
// - Top-right badge REMOVED completely
// - Zero section numbers (01/02/03), zero tilted pills, zero strobe cut-flashes
// - Quiet editorial top-left caption lets the genuine game UI lead
export const Scene3GameplayAct1: React.FC = () => {
  const frame = useCurrentFrame();

  const captions = [
    { start: 0, end: 150, title: "Choose your trade", detail: "Tarp Cloth for a Hoe — Easy or Bold Haggle" },
    { start: 150, end: 345, title: "Listen to the trader", detail: "Follow the rhythm and memorize the vocal cue" },
    { start: 345, end: 660, title: "Echo on the beat", detail: "Land Perfect hits to push the Haggle Bar toward Deal" },
  ];

  const active = captions.find((c) => frame >= c.start && frame < c.end) ?? captions[captions.length - 1];
  const lf = frame - active.start;
  const capT = easeOutQuart(lf / 16);
  const capOut = interpolate(frame, [active.end - 10, active.end], [1, 0], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });

  // Gentle dark paper crossfade across the internal cut at frame 150 (no bright flash)
  const internalCutDip = interpolate(frame, [142, 150, 158], [0, 0.7, 0], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });

  const audioVol = (f: number, total: number) => {
    const fadeIn = interpolate(f, [0, 16], [0, 1], { extrapolateLeft: "clamp", extrapolateRight: "clamp" });
    const fadeOut = interpolate(f, [total - 18, total], [1, 0], { extrapolateLeft: "clamp", extrapolateRight: "clamp" });
    return fadeIn * fadeOut;
  };

  return (
    <AbsoluteFill style={{ backgroundColor: COLORS.inkDeep, overflow: "hidden" }}>
      {/* Quiet warm matte backdrop */}
      <Img
        src={staticFile("img/bg_1.jpg")}
        style={{
          position: "absolute",
          inset: 0,
          width: "100%",
          height: "100%",
          objectFit: "cover",
          filter: "blur(14px) brightness(0.28) saturate(0.75)",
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
          opacity: capT * capOut,
          zIndex: 10,
        }}
      >
        <div
          style={{
            fontFamily: "CoffeeBrunch, sans-serif",
            fontSize: 40,
            color: COLORS.cream,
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
            backgroundColor: COLORS.highlightGold,
            alignSelf: "center",
            opacity: 0.75,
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

      {/* Rock-steady 16:9 Gameplay Frame (1656 x 931) */}
      <div
        style={{
          position: "absolute",
          top: 112,
          left: 132,
          width: 1656,
          height: 931,
          borderRadius: 16,
          overflow: "hidden",
          border: `3px solid rgba(246, 239, 226, 0.78)`,
          boxShadow: SHADOWS.paperLg,
          backgroundColor: COLORS.inkDeep,
        }}
      >
        <Sequence from={0} durationInFrames={150}>
          <OffthreadVideo
            src={staticFile("video/clip_s3_market.mp4")}
            volume={(f) => audioVol(f, 150) * 0.92}
            style={{ width: "100%", height: "100%", objectFit: "cover" }}
          />
        </Sequence>

        <Sequence from={150} durationInFrames={510}>
          <OffthreadVideo
            src={staticFile("video/clip_s3_duel.mp4")}
            volume={(f) => audioVol(f, 510) * 0.98}
            style={{ width: "100%", height: "100%", objectFit: "cover" }}
          />
        </Sequence>

        {internalCutDip > 0.01 && (
          <AbsoluteFill style={{ backgroundColor: COLORS.inkDeep, opacity: internalCutDip, pointerEvents: "none" }} />
        )}
      </div>

      <PaperVignetteOverlay intensity={0.22} />
      <SoftSceneEnvelope durationInFrames={TIMELINE.s3Dur} fadeInFrames={10} fadeOutFrames={12} />
    </AbsoluteFill>
  );
};
