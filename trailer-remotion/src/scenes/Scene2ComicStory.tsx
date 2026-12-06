import React from "react";
import {
  AbsoluteFill,
  Img,
  interpolate,
  staticFile,
  useCurrentFrame,
} from "remotion";
import { COLORS, SHADOWS, TIMELINE, easeOutQuart } from "../theme";
import { PaperVignetteOverlay, SoftSceneEnvelope } from "../components/SharedVisuals";

// Scene 2: 0:04.5 - 0:09.5 (300 frames @ 60fps = 5.0s)
// Refined 4-Panel Comic Intro: smooth ease-out-quart glide, zero bounce, zero floating dust clutter
export const Scene2ComicStory: React.FC = () => {
  const frame = useCurrentFrame();

  const panels = [
    { file: "img/comic_2.png", start: 6, dx: -24, dy: -16 },
    { file: "img/comic_1.png", start: 46, dx: 24, dy: -16 },
    { file: "img/comic_3.png", start: 86, dx: 24, dy: 16 },
    { file: "img/comic_4.png", start: 126, dx: -24, dy: 16 },
  ];

  // Very gentle subtle push across the 5 seconds (feels intentional, not floaty)
  const camScale = interpolate(frame, [0, 300], [0.99, 1.025], {
    extrapolateRight: "clamp",
  });

  const isSecondCaption = frame >= 146;
  const capFrame = isSecondCaption ? frame - 146 : frame - 12;
  const capT = easeOutQuart(Math.max(0, capFrame) / 18);
  const capFadeOut = !isSecondCaption
    ? interpolate(frame, [134, 146], [1, 0], { extrapolateLeft: "clamp", extrapolateRight: "clamp" })
    : 1;

  return (
    <AbsoluteFill style={{ backgroundColor: COLORS.sand, overflow: "hidden" }}>
      <Img
        src={staticFile("img/bg_1.jpg")}
        style={{
          width: "100%",
          height: "100%",
          objectFit: "cover",
          filter: "brightness(0.84) saturate(0.9)",
        }}
      />

      {/* 4 Hand-Drawn Comic Strip Panels */}
      <AbsoluteFill
        style={{
          transform: `scale(${camScale})`,
          transformOrigin: "center center",
        }}
      >
        {panels.map((p, idx) => {
          const lf = frame - p.start;
          if (lf < 0) return null;
          const t = easeOutQuart(lf / 22);
          const tx = interpolate(t, [0, 1], [p.dx, 0]);
          const ty = interpolate(t, [0, 1], [p.dy, 0]);
          const op = interpolate(lf, [0, 12], [0, 1], { extrapolateRight: "clamp" });

          return (
            <Img
              key={idx}
              src={staticFile(p.file)}
              style={{
                position: "absolute",
                inset: 0,
                width: "100%",
                height: "100%",
                objectFit: "contain",
                opacity: op,
                transform: `translate(${tx}px, ${ty}px)`,
                filter: "drop-shadow(0 10px 18px rgba(32, 18, 10, 0.32))",
              }}
            />
          );
        })}
      </AbsoluteFill>

      {/* Level, dignified narrative caption strip (zero tilt, soft paper shadow) */}
      <div
        style={{
          position: "absolute",
          left: 0,
          right: 0,
          top: "50%",
          transform: `translateY(-50%) translateY(${interpolate(capT, [0, 1], [10, 0])}px)`,
          display: "flex",
          justifyContent: "center",
          opacity: capT * capFadeOut,
        }}
      >
        <div
          style={{
            padding: "16px 40px",
            backgroundColor: isSecondCaption ? COLORS.primaryOrangeSoft : COLORS.ink,
            color: COLORS.cream,
            border: `3px solid ${COLORS.cream}`,
            borderRadius: 12,
            boxShadow: SHADOWS.paperLg,
            fontFamily: "Almendra, serif",
            fontSize: 34,
            letterSpacing: 1.2,
          }}
        >
          {isSecondCaption
            ? "Only primitive voices remain. Barter your way to The First Voice."
            : "After the blast, humanity lost its language."}
        </div>
      </div>

      <PaperVignetteOverlay intensity={0.34} />
      <SoftSceneEnvelope durationInFrames={TIMELINE.s2Dur} fadeInFrames={10} fadeOutFrames={12} />
    </AbsoluteFill>
  );
};
