import { Easing, Img, interpolate, Interactive, staticFile, useCurrentFrame } from "remotion";
import { COLORS, FONT } from "./theme";

// Closing card: icon, name, tagline and the call to action.
const EndCardInner = ({ tagline, cta }: { readonly tagline: string; readonly cta: string }) => {
  const frame = useCurrentFrame();
  const pop = interpolate(frame, [0, 12], [0.5, 1], {
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
    easing: Easing.bezier(0.34, 1.56, 0.64, 1),
    output: "perceptual-scale",
  });
  return (
    <div
      style={{
        position: "absolute",
        inset: 0,
        display: "flex",
        flexDirection: "column",
        alignItems: "center",
        justifyContent: "center",
        fontFamily: FONT,
        fontWeight: 800,
        color: "white",
        textAlign: "center",
        gap: 36,
      }}
    >
      <Img
        src={staticFile("icon.png")}
        style={{ width: 360, height: 360, borderRadius: 82, boxShadow: "0 30px 60px rgba(20,10,60,0.4)", scale: pop }}
      />
      <div style={{ fontSize: 130, lineHeight: 1, textShadow: "0 10px 0 rgba(27,21,48,0.3)" }}>
        <span style={{ color: COLORS.gold }}>Jelly</span>Pebble
      </div>
      <div style={{ fontSize: 58, opacity: 0.92 }}>{tagline}</div>
      {cta && <div
        style={{
          marginTop: 30,
          fontSize: 48,
          background: "white",
          color: COLORS.violetBottom,
          padding: "26px 54px",
          borderRadius: 60,
          opacity: interpolate(frame, [10, 18], [0, 1], { extrapolateLeft: "clamp", extrapolateRight: "clamp" }),
        }}
      >
        {cta}
      </div>}
    </div>
  );
};

export const EndCard = Interactive.create({
  Component: EndCardInner,
  layout: "absolute-fill",
  schema: {
    tagline: { type: "string", default: "Drop · Merge · Grow", description: "Tagline" },
    cta: { type: "string", default: "", description: "Call to action (empty = hidden)" },
  },
});
