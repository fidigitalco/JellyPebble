import { Easing, Img, interpolate, Interactive, staticFile, useCurrentFrame } from "remotion";
import { COLORS } from "./theme";

// Real recorded gameplay (tools/capture_gameplay.gd, 30 fps JPG sequence)
// inside a phone frame. Frames are data-driven, so they are not editable in Studio.
const GameplayInner = ({ zoom }: { readonly zoom: number }) => {
  const frame = useCurrentFrame();
  const w = 1080 * zoom;
  const h = 1920 * zoom;
  const idx = String(Math.min(frame, 329)).padStart(4, "0");
  return (
    <div
      style={{
        position: "absolute",
        left: (1080 - w) / 2 - 18,
        top: 470,
        width: w + 36,
        height: h + 36,
        borderRadius: 86,
        background: COLORS.ink,
        boxShadow: "0 40px 80px rgba(20,10,60,0.45)",
        padding: 18,
        boxSizing: "border-box",
        translate: interpolate(frame, [0, 12], ["0px 500px", "0px 0px"], {
          extrapolateLeft: "clamp",
          extrapolateRight: "clamp",
          easing: Easing.bezier(0.16, 1, 0.3, 1),
        }),
      }}
    >
      <Img
        src={staticFile(`gameplay/f_${idx}.jpg`)}
        style={{ width: w, height: h, borderRadius: 70, display: "block" }}
      />
    </div>
  );
};

export const GameplayScene = Interactive.create({
  Component: GameplayInner,
  layout: "absolute-fill",
  schema: {
    zoom: { type: "number", default: 0.74, min: 0.5, max: 1, step: 0.01, description: "Phone size", hiddenFromList: false },
  },
});
