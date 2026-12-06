import React from "react";
import { AbsoluteFill, Audio, Sequence, interpolate, staticFile } from "remotion";
import { TIMELINE } from "./theme";
import { GlobalFontStyles } from "./components/SharedVisuals";
import { Scene1ColdOpen } from "./scenes/Scene1ColdOpen";
import { Scene2ComicStory } from "./scenes/Scene2ComicStory";
import { Scene3GameplayAct1 } from "./scenes/Scene3GameplayAct1";
import { Scene4VoicesAndBarter } from "./scenes/Scene4VoicesAndBarter";
import { Scene5RivalsSplash } from "./scenes/Scene5RivalsSplash";
import { Scene6FinalStandClimax } from "./scenes/Scene6FinalStandClimax";
import { Scene7EndSlate } from "./scenes/Scene7EndSlate";

export const TrailerComposition: React.FC = () => {
  return (
    <AbsoluteFill style={{ backgroundColor: "#241812" }}>
      <GlobalFontStyles />

      {/* ============================================================
          VISUAL TRACKS (7 Refined Scenes — 51.5s / 3090 frames @ 60fps)
          ============================================================ */}

      <Sequence from={TIMELINE.s1Start} durationInFrames={TIMELINE.s1Dur} name="01_ColdOpen">
        <Scene1ColdOpen />
      </Sequence>

      <Sequence from={TIMELINE.s2Start} durationInFrames={TIMELINE.s2Dur} name="02_ComicStory">
        <Scene2ComicStory />
      </Sequence>

      <Sequence from={TIMELINE.s3Start} durationInFrames={TIMELINE.s3Dur} name="03_GameplayAct1">
        <Scene3GameplayAct1 />
      </Sequence>

      <Sequence from={TIMELINE.s4Start} durationInFrames={TIMELINE.s4Dur} name="04_VoicesAndBarter">
        <Scene4VoicesAndBarter />
      </Sequence>

      <Sequence from={TIMELINE.s5Start} durationInFrames={TIMELINE.s5Dur} name="05_RivalsSplash">
        <Scene5RivalsSplash />
      </Sequence>

      <Sequence from={TIMELINE.s6Start} durationInFrames={TIMELINE.s6Dur} name="06_FinalStandClimax">
        <Scene6FinalStandClimax />
      </Sequence>

      <Sequence from={TIMELINE.s7Start} durationInFrames={TIMELINE.s7Dur} name="07_EndSlate">
        <Scene7EndSlate />
      </Sequence>

      {/* ============================================================
          ORGANIC SOUND DESIGN (Audited Anti-AI-Slop Audio Mix)
          - NO repeated robotic bold_haggle_locked.wav buzzer spam
          - NO synthetic 8-frame vocal arpeggio machine-gun
          - NO stacking 4 identical tings
          - Uses real game themes (title_screen, marketplace) + authentic gameplay audio
          ============================================================ */}

      {/* Audio Arc 1: Warm evocative Title Screen theme across Cold Open + Comic Intro (0:00 - 0:09.5) */}
      <Sequence from={0} durationInFrames={570}>
        <Audio
          src={staticFile("audio/title_screen.mp3")}
          startFrom={Math.round(0.4 * 60)}
          volume={(f) => {
            const fadeIn = interpolate(f, [0, 18], [0, 0.72], { extrapolateLeft: "clamp", extrapolateRight: "clamp" });
            const fadeOut = interpolate(f, [535, 570], [1, 0], { extrapolateLeft: "clamp", extrapolateRight: "clamp" });
            return fadeIn * fadeOut;
          }}
        />
      </Sequence>

      {/* Cold Open: Subtle organic wooden percussion (conga / soft beat tap) — warm & natural, zero metallic buzz */}
      <Sequence from={4} durationInFrames={36}>
        <Audio src={staticFile("audio/conga_downbeat.wav")} volume={0.34} />
      </Sequence>
      <Sequence from={67} durationInFrames={16}>
        <Audio src={staticFile("audio/beat_tap.wav")} volume={0.36} />
      </Sequence>
      <Sequence from={130} durationInFrames={36}>
        <Audio src={staticFile("audio/conga_downbeat.wav")} volume={0.42} />
      </Sequence>

      {/* Comic Intro: Gentle paper-turn rustles synced to the 4 comic panels */}
      <Sequence from={276} durationInFrames={32}>
        <Audio src={staticFile("audio/comic_fade_1.wav")} volume={0.42} />
      </Sequence>
      <Sequence from={316} durationInFrames={32}>
        <Audio src={staticFile("audio/comic_fade_2.wav")} volume={0.42} />
      </Sequence>
      <Sequence from={356} durationInFrames={32}>
        <Audio src={staticFile("audio/comic_fade_3.wav")} volume={0.42} />
      </Sequence>
      <Sequence from={396} durationInFrames={32}>
        <Audio src={staticFile("audio/comic_fade_1.wav")} volume={0.42} />
      </Sequence>

      {/* Scene 3 (570 - 1230): 100% pure authentic gameplay audio via OffthreadVideo */}

      {/* Audio Arc 2: Warm melodic Marketplace Theme across 4 Voices, Barter Chain & 4 Rivals (0:20.5 - 0:35.5) */}
      <Sequence from={1230} durationInFrames={900}>
        <Audio
          src={staticFile("audio/marketplace.mp3")}
          startFrom={Math.round(2.0 * 60)}
          volume={(f) => {
            const fadeIn = interpolate(f, [0, 24], [0, 0.58], { extrapolateLeft: "clamp", extrapolateRight: "clamp" });
            const fadeOut = interpolate(f, [865, 900], [1, 0], { extrapolateLeft: "clamp", extrapolateRight: "clamp" });
            return fadeIn * fadeOut;
          }}
        />
      </Sequence>

      {/* Scene 4A: Clean, spaced authentic vowel notes (0.7s apart — natural musical demonstration) */}
      <Sequence from={1260} durationInFrames={30}>
        <Audio src={staticFile("audio/player_A.wav")} volume={0.72} />
      </Sequence>
      <Sequence from={1302} durationInFrames={30}>
        <Audio src={staticFile("audio/farmer_S.wav")} volume={0.72} />
      </Sequence>
      <Sequence from={1344} durationInFrames={30}>
        <Audio src={staticFile("audio/blacksmith_D.wav")} volume={0.72} />
      </Sequence>
      <Sequence from={1386} durationInFrames={30}>
        <Audio src={staticFile("audio/tribal_leader_F.wav")} volume={0.74} />
      </Sequence>

      {/* Scene 4B: One subtle chime when The First Voice artifact completes the barter chain */}
      <Sequence from={1542} durationInFrames={45}>
        <Audio src={staticFile("audio/perfect_ting.wav")} volume={0.44} />
      </Sequence>

      {/* Scene 5: One clean signature character voice per Rival (zero buzzer lock spam!) */}
      <Sequence from={1666} durationInFrames={30}>
        <Audio src={staticFile("audio/elder_trader_A.wav")} volume={0.68} />
      </Sequence>
      <Sequence from={1786} durationInFrames={30}>
        <Audio src={staticFile("audio/farmer_S.wav")} volume={0.68} />
      </Sequence>
      <Sequence from={1906} durationInFrames={30}>
        <Audio src={staticFile("audio/blacksmith_D.wav")} volume={0.72} />
      </Sequence>
      <Sequence from={2026} durationInFrames={30}>
        <Audio src={staticFile("audio/tribal_leader_F.wav")} volume={0.76} />
      </Sequence>

      {/* Scene 6 (2130 - 2790): 100% pure authentic Final Stand + Quick Deal gameplay audio via OffthreadVideo */}

      {/* Audio Arc 3: Warm Fanfare + Title Screen acoustic outro (0:46.5 - 0:51.5) */}
      <Sequence from={2790} durationInFrames={95}>
        <Audio src={staticFile("audio/barter_fanfare.wav")} volume={0.55} />
      </Sequence>
      <Sequence from={2790} durationInFrames={300}>
        <Audio
          src={staticFile("audio/title_screen.mp3")}
          startFrom={Math.round(14.0 * 60)}
          volume={(f) => {
            const fadeIn = interpolate(f, [0, 36], [0, 0.68], { extrapolateLeft: "clamp", extrapolateRight: "clamp" });
            const fadeOut = interpolate(f, [235, 300], [1, 0], { extrapolateLeft: "clamp", extrapolateRight: "clamp" });
            return fadeIn * fadeOut;
          }}
        />
      </Sequence>
    </AbsoluteFill>
  );
};
