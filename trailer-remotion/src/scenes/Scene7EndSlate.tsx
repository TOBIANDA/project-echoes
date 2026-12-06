import React from "react";
import {
  AbsoluteFill,
  Img,
  interpolate,
  staticFile,
  useCurrentFrame,
} from "remotion";
import { COLORS, SHADOWS, TIMELINE, VOWELS, easeOutExpo, easeOutQuart } from "../theme";
import {
  AnimatedGameLogo,
  PaperVignetteOverlay,
  SoftSceneEnvelope,
  SubtleDesertDust,
  VowelBadge,
} from "../components/SharedVisuals";

// Scene 7: 0:46.5 - 0:51.5 (300 frames @ 60fps = 5.0s)
// 100% Authentic Artist Assets (bg_1.jpg + crowd-left/right silhouettes + layered PROJEKT: EKHOS logo + item_cassette.png)
// Zero AI-generated backgrounds or silhouettes!
export const Scene7EndSlate: React.FC = () => {
  const frame = useCurrentFrame();

  const crowdT = easeOutExpo(Math.max(0, frame - 6) / 28);
  const cassetteT = easeOutExpo(Math.max(0, frame - 14) / 28);
  const copyT = easeOutQuart(Math.max(0, frame - 20) / 24);
  const ctaT = easeOutQuart(Math.max(0, frame - 32) / 22);

  const bgScale = interpolate(frame, [0, 300], [1.01, 1.045]);
  const finalFadeOut = interpolate(frame, [268, 300], [0, 1], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });

  return (
    <AbsoluteFill style={{ backgroundColor: COLORS.inkDeep, overflow: "hidden" }}>
      {/* Artist's authentic paper-cutout ruins background (bg_1.jpg) */}
      <Img
        src={staticFile("img/bg_1.jpg")}
        style={{
          position: "absolute",
          inset: 0,
          width: "100%",
          height: "100%",
          objectFit: "cover",
          transform: `scale(${bgScale})`,
          filter: "brightness(0.76) saturate(0.95)",
        }}
      />

      {/* Artist's authentic marketplace crowd silhouettes framing the desert floor */}
      <Img
        src={staticFile("img/crowd-left.png")}
        style={{
          position: "absolute",
          left: -70,
          bottom: -55,
          width: "56%",
          opacity: crowdT * 0.65,
          transform: `translateX(${interpolate(crowdT, [0, 1], [-24, 0])}px)`,
        }}
      />
      <Img
        src={staticFile("img/crowd-right.png")}
        style={{
          position: "absolute",
          right: -70,
          bottom: -55,
          width: "56%",
          opacity: crowdT * 0.55,
          transform: `translateX(${interpolate(crowdT, [0, 1], [24, 0])}px)`,
        }}
      />

      {/* Warm atmospheric dusk scrim for clean contrast */}
      <AbsoluteFill
        style={{
          background:
            "linear-gradient(180deg, rgba(24,14,8,0.46) 0%, rgba(24,14,8,0.22) 48%, rgba(24,14,8,0.78) 100%)",
        }}
      />

      <SubtleDesertDust count={12} />

      {/* Right Artifact: Artist's The First Voice Cassette */}
      <div
        style={{
          position: "absolute",
          right: 118,
          bottom: 145,
          display: "flex",
          flexDirection: "column",
          alignItems: "center",
          gap: 14,
          transform: `translateY(${interpolate(cassetteT, [0, 1], [20, 0])}px)`,
          opacity: cassetteT,
        }}
      >
        <Img
          src={staticFile("img/item_cassette.png")}
          style={{
            width: 236,
            height: 236,
            objectFit: "contain",
            filter: "drop-shadow(0 16px 26px rgba(18, 10, 6, 0.55))",
          }}
        />
        <div
          style={{
            padding: "6px 18px",
            borderRadius: 8,
            backgroundColor: "rgba(16, 27, 23, 0.92)",
            border: `2px solid ${COLORS.bossGold}`,
            color: COLORS.highlightGold,
            fontFamily: "Almendra, serif",
            fontSize: 21,
            letterSpacing: 1.8,
            boxShadow: SHADOWS.paperSm,
          }}
        >
          THE FIRST VOICE
        </div>
      </div>

      {/* CENTER HERO STACK */}
      <AbsoluteFill
        style={{
          display: "flex",
          flexDirection: "column",
          alignItems: "center",
          justifyContent: "center",
          gap: 24,
          paddingBottom: 16,
        }}
      >
        <AnimatedGameLogo scale={0.94} enterFrame={4} />

        <div
          style={{
            fontFamily: "CoffeeBrunch, sans-serif",
            fontSize: 44,
            letterSpacing: 2,
            color: COLORS.cream,
            textShadow: SHADOWS.textCrisp,
            opacity: copyT,
            transform: `translateY(${interpolate(copyT, [0, 1], [12, 0])}px)`,
          }}
        >
          Speak in Rhythm. Barter to Survive.
        </div>

        {/* 4 Steady Vowel Medallions */}
        <div
          style={{
            display: "flex",
            gap: 20,
            opacity: copyT,
          }}
        >
          {VOWELS.map((v) => (
            <VowelBadge
              key={v.key}
              keyChar={v.key}
              vowel={v.vowel}
              color={v.color}
              size={76}
            />
          ))}
        </div>

        {/* Dignified Primary Orange CTA */}
        <div
          style={{
            marginTop: 10,
            padding: "18px 56px",
            borderRadius: 12,
            backgroundColor: COLORS.primaryOrange,
            border: `3px solid ${COLORS.cream}`,
            boxShadow: SHADOWS.paperLg,
            fontFamily: "CoffeeBrunch, sans-serif",
            fontSize: 38,
            letterSpacing: 2.5,
            color: COLORS.cream,
            opacity: ctaT,
            transform: `translateY(${interpolate(ctaT, [0, 1], [10, 0])}px)`,
          }}
        >
          PLAY NOW • PC / WEBGL
        </div>

        <div
          style={{
            fontFamily: "Almendra, serif",
            fontSize: 23,
            letterSpacing: 2,
            color: COLORS.sand,
            opacity: ctaT * 0.9,
            textShadow: SHADOWS.textCrisp,
          }}
        >
          Rhythm-Based Negotiation • 4 Rivals • 5 Barter Items
        </div>
      </AbsoluteFill>

      <PaperVignetteOverlay intensity={0.42} />
      <SoftSceneEnvelope durationInFrames={TIMELINE.s7Dur} fadeInFrames={12} fadeOutFrames={0} />
      <AbsoluteFill style={{ backgroundColor: COLORS.inkDeep, opacity: finalFadeOut, pointerEvents: "none" }} />
    </AbsoluteFill>
  );
};
