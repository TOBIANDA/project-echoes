import React from "react";
import { AbsoluteFill, Img, interpolate, staticFile, useCurrentFrame } from "remotion";
import { COLORS, SHADOWS, easeOutExpo, easeOutQuart } from "../theme";

export const GlobalFontStyles: React.FC = () => {
  const css = `
    @font-face {
      font-family: 'Almendra';
      src: url('${staticFile("fonts/Almendra-Regular.ttf")}') format('truetype');
      font-weight: 400 700;
      font-style: normal;
    }
    @font-face {
      font-family: 'CoffeeBrunch';
      src: url('${staticFile("fonts/CoffeeBrunch-vnrMM.ttf")}') format('truetype');
      font-weight: 400 800;
      font-style: normal;
    }
    * {
      box-sizing: border-box;
    }
  `;
  return <style>{css}</style>;
};

export const PaperVignetteOverlay: React.FC<{ intensity?: number }> = ({ intensity = 0.36 }) => {
  return (
    <AbsoluteFill
      style={{
        pointerEvents: "none",
        background:
          "radial-gradient(ellipse at center, rgba(0,0,0,0) 58%, rgba(28, 17, 10, 0.72) 100%)",
        opacity: intensity,
      }}
    />
  );
};

// Gentle warm dark-paper dissolve transition at scene start/end (replaces jarring white strobe flashes)
export const SoftSceneEnvelope: React.FC<{
  durationInFrames: number;
  fadeInFrames?: number;
  fadeOutFrames?: number;
}> = ({ durationInFrames, fadeInFrames = 10, fadeOutFrames = 12 }) => {
  const frame = useCurrentFrame();
  const inOp =
    fadeInFrames > 0
      ? interpolate(frame, [0, fadeInFrames], [0.85, 0], { extrapolateLeft: "clamp", extrapolateRight: "clamp" })
      : 0;
  const outOp =
    fadeOutFrames > 0
      ? interpolate(frame, [durationInFrames - fadeOutFrames, durationInFrames], [0, 0.85], {
          extrapolateLeft: "clamp",
          extrapolateRight: "clamp",
        })
      : 0;
  const op = Math.max(inOp, outOp);
  if (op <= 0.005) return null;
  return (
    <AbsoluteFill
      style={{
        backgroundColor: COLORS.inkDeep,
        opacity: op,
        pointerEvents: "none",
      }}
    />
  );
};

// Subtle warm desert dust motes — reserved ONLY for atmospheric sunset End Slate
export const SubtleDesertDust: React.FC<{ count?: number }> = ({ count = 14 }) => {
  const frame = useCurrentFrame();
  const motes = Array.from({ length: count }, (_, i) => {
    const seed = (i + 1) * 137.5;
    const baseX = (seed * 19.3) % 1920;
    const baseY = (seed * 31.7) % 1080;
    const speedX = 0.25 + ((i * 5) % 4) * 0.12;
    const speedY = -0.18 - ((i * 7) % 3) * 0.1;
    const size = 3 + (i % 3) * 1.5;
    const x = ((baseX + frame * speedX) % 1960) - 20;
    const y = (((baseY + frame * speedY) % 1120) + 1120) % 1120 - 20;
    const op = 0.14 + 0.2 * Math.abs(Math.sin(frame * 0.025 + i));
    return { x, y, size, op };
  });

  return (
    <AbsoluteFill style={{ pointerEvents: "none", overflow: "hidden" }}>
      {motes.map((m, idx) => (
        <div
          key={idx}
          style={{
            position: "absolute",
            left: m.x,
            top: m.y,
            width: m.size,
            height: m.size,
            borderRadius: "50%",
            backgroundColor: COLORS.sand,
            opacity: m.op,
          }}
        />
      ))}
    </AbsoluteFill>
  );
};

// Authentic paper-crafted vowel medallion — soft directional shadow, zero neon halo
export const VowelBadge: React.FC<{
  keyChar: string;
  vowel: string;
  color: string;
  size?: number;
  emphasis?: number; // 0..1 gentle accent pulse when its vocal plays
}> = ({ keyChar, vowel, color, size = 148, emphasis = 0 }) => {
  const scale = 1 + emphasis * 0.06;
  return (
    <div
      style={{
        position: "relative",
        width: size,
        height: size,
        display: "flex",
        alignItems: "center",
        justifyContent: "center",
        transform: `scale(${scale})`,
      }}
    >
      {emphasis > 0.02 && (
        <div
          style={{
            position: "absolute",
            inset: -10,
            borderRadius: "50%",
            border: `2px solid ${COLORS.cream}`,
            opacity: emphasis * 0.55,
            transform: `scale(${1 + (1 - emphasis) * 0.24})`,
          }}
        />
      )}
      <div
        style={{
          width: size,
          height: size,
          borderRadius: "50%",
          backgroundColor: color,
          border: `4px solid ${COLORS.cream}`,
          boxShadow: SHADOWS.paperMd,
          display: "flex",
          flexDirection: "column",
          alignItems: "center",
          justifyContent: "center",
        }}
      >
        <div
          style={{
            fontFamily: "CoffeeBrunch, sans-serif",
            fontSize: size * 0.42,
            lineHeight: 0.96,
            color: COLORS.cream,
            textShadow: "0 2px 6px rgba(24, 14, 8, 0.38)",
          }}
        >
          {keyChar}
        </div>
        <div
          style={{
            fontFamily: "Almendra, serif",
            fontSize: size * 0.2,
            letterSpacing: 1.5,
            color: COLORS.sand,
            marginTop: 2,
          }}
        >
          {vowel}
        </div>
      </div>
    </div>
  );
};

// Crisp authored SVG arrow (replaces raw Unicode arrow per craft-floor.md)
export const ProgressionArrow: React.FC<{ opacity?: number; color?: string }> = ({
  opacity = 1,
  color = COLORS.umber,
}) => (
  <svg
    width="34"
    height="24"
    viewBox="0 0 34 24"
    fill="none"
    style={{ opacity, flexShrink: 0 }}
  >
    <path
      d="M2 12H30M30 12L21 4M30 12L21 20"
      stroke={color}
      strokeWidth="3"
      strokeLinecap="round"
      strokeLinejoin="round"
    />
  </svg>
);

// Layered PROJEKT: EKHOS logo — smooth exponential settle, zero bounce/trampoline overshoot
export const AnimatedGameLogo: React.FC<{
  scale?: number;
  enterFrame?: number;
}> = ({ scale = 1, enterFrame = 0 }) => {
  const frame = useCurrentFrame();
  const f = Math.max(0, frame - enterFrame);

  const mainT = easeOutExpo(f / 26);
  const decorT = easeOutQuart(Math.max(0, f - 6) / 26);

  const finalScale = scale * interpolate(mainT, [0, 1], [0.95, 1]);
  const translateY = interpolate(mainT, [0, 1], [14, 0]);
  const opacity = interpolate(f, [0, 12], [0, 1], { extrapolateRight: "clamp" });

  return (
    <div
      style={{
        position: "relative",
        width: 1080,
        height: 342,
        transform: `translateY(${translateY}px) scale(${finalScale})`,
        opacity,
        filter: "drop-shadow(0 14px 24px rgba(24, 14, 8, 0.42))",
      }}
    >
      {/* Left emblem swirl decor */}
      <Img
        src={staticFile("img/LOGO-decor1.png")}
        style={{
          position: "absolute",
          left: 48,
          top: 38,
          width: 248,
          opacity: decorT,
          transform: `translateX(${interpolate(decorT, [0, 1], [-16, 0])}px)`,
        }}
      />
      {/* Main crumpled-paper PROJEKT: EKHOS cutout */}
      <Img
        src={staticFile("img/LOGO-base-cutout.png")}
        style={{
          position: "absolute",
          left: 0,
          top: 0,
          width: 1080,
          height: 342,
          objectFit: "contain",
        }}
      />
      {/* Right green shard decors */}
      <Img
        src={staticFile("img/LOGO-decor3.png")}
        style={{
          position: "absolute",
          right: 78,
          top: 44,
          width: 112,
          opacity: decorT,
          transform: `translateX(${interpolate(decorT, [0, 1], [16, 0])}px)`,
        }}
      />
      <Img
        src={staticFile("img/LOGO-decor4.png")}
        style={{
          position: "absolute",
          right: 92,
          bottom: 22,
          width: 96,
          opacity: decorT,
          transform: `translateX(${interpolate(decorT, [0, 1], [14, 0])}px)`,
        }}
      />
    </div>
  );
};
