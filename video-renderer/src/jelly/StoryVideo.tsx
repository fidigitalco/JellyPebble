import { Audio } from "@remotion/media";
import { interpolate, Sequence, staticFile, Track, useVideoConfig } from "remotion";
import capture from "../../public/gameplay/events.json";
import { Backdrop } from "./Backdrop";
import { Caption } from "./Caption";
import { EndCard } from "./EndCard";
import { GameplayScene } from "./GameplayScene";
import { HookScene } from "./HookScene";

type CaptureEvent = { t: number; type: string; level?: number; chain?: number };

// 15 s Instagram story, 1080x1920. Text stays inside the story safe zone
// (roughly y 250..1600) so the Instagram UI never covers it.
export const StoryVideo: React.FC = () => {
  const { fps, durationInFrames } = useVideoConfig();
  const gameplayFrom = 2 * fps;
  return (
    <>
      <Backdrop />
      <Track name="Scenes">
        <HookScene name="Hook" durationInFrames={2 * fps} title="Can you grow a Moonpebble?" />
        <GameplayScene name="Gameplay" from={gameplayFrom} durationInFrames={11 * fps} zoom={0.74} />
        <EndCard
          name="End card"
          from={13 * fps}
          durationInFrames={2 * fps}
          tagline="Drop · Merge · Grow"
          cta=""
        />
      </Track>
      <Track name="Captions">
        <Caption name="Drop" style={{ fontSize: 84, color: "white" }} from={2 * fps} durationInFrames={2.5 * fps}>Drop the pebbles</Caption>
        <Caption name="Merge" style={{ fontSize: 84, color: "white" }} from={4.5 * fps} durationInFrames={3 * fps}>Merge the same colors</Caption>
        <Caption name="Chain" style={{ fontSize: 84, color: "white" }} from={7.5 * fps} durationInFrames={3 * fps}>Build chain combos!</Caption>
        <Caption name="Levels" style={{ fontSize: 84, color: "white" }} from={10.5 * fps} durationInFrames={2.5 * fps}>100 levels · Play offline</Caption>
      </Track>
      <Track name="Music">
        <Audio
          src={staticFile("audio/music_loop.wav")}
          volume={(f) =>
            interpolate(f, [0, 10, durationInFrames - 20, durationInFrames], [0, 0.45, 0.45, 0], {
              extrapolateLeft: "clamp",
              extrapolateRight: "clamp",
            })
          }
        />
      </Track>
      {/* Sound effects placed at the moments recorded in events.json (data-driven). */}
      <Track name="Gameplay SFX">
        <Sequence name="Hook landing" from={14} durationInFrames={fps}>
          <Audio src={staticFile("audio/merge_5.wav")} volume={0.7} />
        </Sequence>
        {(capture.events as CaptureEvent[]).map((e, i) => (
          <Sequence key={i} name={`${e.type} ${e.t}`} from={gameplayFrom + e.t} durationInFrames={fps}>
            {e.type === "drop" && <Audio src={staticFile("audio/drop.wav")} volume={0.28} />}
            {e.type === "merge" && <Audio src={staticFile(`audio/merge_${e.level}.wav`)} volume={0.55} />}
            {e.type === "merge" && (e.chain ?? 1) >= 2 && <Audio src={staticFile("audio/chain.wav")} volume={0.4} />}
          </Sequence>
        ))}
        <Sequence name="End card sound" from={13 * fps} durationInFrames={fps}>
          <Audio src={staticFile("audio/levelup.wav")} volume={0.7} />
        </Sequence>
      </Track>
    </>
  );
};
