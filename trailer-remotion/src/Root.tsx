import React from "react";
import { Composition } from "remotion";
import { FPS, HEIGHT, TIMELINE, WIDTH } from "./theme";
import { TrailerComposition } from "./TrailerComposition";

export const RemotionRoot: React.FC = () => {
  return (
    <Composition
      id="ProjektEkhosTrailer"
      component={TrailerComposition}
      durationInFrames={TIMELINE.totalFrames}
      fps={FPS}
      width={WIDTH}
      height={HEIGHT}
    />
  );
};
