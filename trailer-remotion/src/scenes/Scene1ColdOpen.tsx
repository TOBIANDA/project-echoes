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
import { AnimatedGameLogo, PaperVignetteOverlay, SoftSceneEnvelope } from "../components/SharedVisuals";

// Scene 1: 0:00.0 - 0:04.5 (270 frames @ 60fps)
// Audited Anti-Slop Cold Open:
// - Zero eyebrow labels above headings (craft-floor.md)
// - Zero camera shake or strobe flashes (quieter.md)
// - Generous 1.05s steady read time per statement + 1.35s clean logo reveal
export const Scene1ColdOpen: React.FC = () => {
  const frame = useCurrentFrame();

  const slides = [
    { start: 0, dur: 63, text: "NO WORDS.", color: COLORS.cream, clip: "video/clip_s1_a.mp4" },
    { start: 63, dur: 63, text: "NO MONEY.", color: COLORS.cream, clip: "video/clip_s1_b.mp4" },
    { start: 126, dur: 63, text: "ONLY RHYTHM.", color: COLORS.highlightGold, clip: "video/clip_s1_c.mp4" },
  ];

  const isLogoPhase = frame >= 189;

  if (!isLogoPhase) {
    const activeIdx = frame < 63 ? 0 : frame < 126 ? 1 : 2;
    const cur = slides[activeIdx];
    const lf = frame - cur.start;

    const enterT = easeOutQuart(lf / 14);
    const textY = interpolate(enterT, [0, 1], [16, 0]);
    const textOp = interpolate(lf, [0, 8, cur.dur - 8, cur.dur], [0, 1, 1, 0], {
      extrapolateLeft: "clamp",
      extrapolateRight: "clamp",
    });
    const bgScale = interpolate(lf, [0, cur.dur], [1.02, 1.045]);

    return (
      <AbsoluteFill style={{ backgroundColor: COLORS.inkDeep, overflow: "hidden" }}>
        {/* Real gameplay plate underneath with gentle steady scale */}
        <AbsoluteFill
          style={{
            transform: `scale(${bgScale})`,
            filter: "brightness(0.46) contrast(1.06)",
          }}
        >
          <Sequence from={cur.start} durationInFrames={cur.dur}>
            <OffthreadVideo
              src={staticFile(cur.clip)}
              muted
              style={{ width: "100%", height: "100%", objectFit: "cover" }}
            />
          </Sequence>
        </AbsoluteFill>

        {/* Warm desert dusk gradient for reliable >= 7:1 text contrast */}
        <AbsoluteFill
          style={{
            background:
              "radial-gradient(ellipse at center, rgba(36, 24, 18, 0.35) 0%, rgba(28, 17, 10, 0.78) 100%)",
          }}
        />

        {/* Single authoritative headline — zero eyebrow, zero muddy stroke */}
        <AbsoluteFill
          style={{
            display: "flex",
            alignItems: "center",
            justifyContent: "center",
          }}
        >
          <div
            style={{
              fontFamily: "CoffeeBrunch, sans-serif",
              fontSize: 152,
              letterSpacing: 3,
              color: cur.color,
              transform: `translateY(${textY}px)`,
              opacity: textOp,
              textShadow: SHADOWS.textCrisp,
            }}
          >
            {cur.text}
          </div>
        </AbsoluteFill>

        <PaperVignetteOverlay intensity={0.48} />
        {frame < 10 && <SoftSceneEnvelope durationInFrames={TIMELINE.s1Dur} fadeInFrames={10} fadeOutFrames={0} />}
      </AbsoluteFill>
    );
  }

  // Logo Reveal (frames 189 - 269 = 1.35s) — 100% authentic artist bg_1.jpg + crowd silhouettes
  const lf = frame - 189;
  const bgScale = interpolate(lf, [0, 81], [1.02, 1.05]);

  return (
    <AbsoluteFill style={{ backgroundColor: COLORS.inkDeep, overflow: "hidden" }}>
      <Img
        src={staticFile("img/bg_1.jpg")}
        style={{
          width: "100%",
          height: "100%",
          objectFit: "cover",
          transform: `scale(${bgScale})`,
          filter: "brightness(0.84) saturate(0.95)",
        }}
      />
      <Img
        src={staticFile("img/crowd-back.png")}
        style={{
          position: "absolute",
          bottom: -50,
          left: 0,
          width: "100%",
          opacity: 0.32,
        }}
      />
      <AbsoluteFill
        style={{
          background:
            "radial-gradient(ellipse at center, rgba(36, 24, 18, 0.14) 0%, rgba(28, 17, 10, 0.56) 100%)",
        }}
      />

      <AbsoluteFill
        style={{
          display: "flex",
          flexDirection: "column",
          alignItems: "center",
          justifyContent: "center",
        }}
      >
        <AnimatedGameLogo scale={1.1} enterFrame={189} />
      </AbsoluteFill>

      <PaperVignetteOverlay intensity={0.4} />
      <SoftSceneEnvelope durationInFrames={TIMELINE.s1Dur} fadeInFrames={0} fadeOutFrames={12} />
    </AbsoluteFill>
  );
};
