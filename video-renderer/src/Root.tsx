import { Composition, Still } from "remotion";
import { MyComposition } from "./Composition";
import { StoryCover } from "./jelly/StoryCover";
import { StoryVideo } from "./jelly/StoryVideo";
import { fontReady } from "./jelly/theme";

export const RemotionRoot: React.FC = () => {
  return (
    <>
      <MyComposition />
      <Composition
        id="JellyStory"
        component={StoryVideo}
        durationInFrames={450}
        fps={30}
        width={1080}
        height={1920}
        calculateMetadata={async () => {
          await fontReady;
          return {};
        }}
      />
      <Still
        id="JellyStoryCover"
        component={StoryCover}
        width={1080}
        height={1920}
        defaultProps={{
          headline: "Can you grow a Moonpebble?",
          tagline: "Drop · Merge · Grow",
          cta: "",
        }}
        calculateMetadata={async () => {
          await fontReady;
          return {};
        }}
      />
    </>
  );
};
