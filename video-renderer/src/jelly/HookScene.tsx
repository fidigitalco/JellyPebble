import { Easing, Img, interpolate, Interactive, staticFile, useCurrentFrame } from "remotion";
import { FONT } from "./theme";

// Opening: three jelly pebbles drop in and bounce, then the hook question.
const HookInner = ({ title }: { readonly title: string }) => {
  const frame = useCurrentFrame();
  const drops = [
    { src: "pebbles/p1.png", x: 250, size: 300, delay: 0 },
    { src: "pebbles/p5.png", x: 820, size: 250, delay: 6 },
    { src: "pebbles/p10.png", x: 540, size: 380, delay: 12 },
  ];
  return (
    <>
      {drops.map((d) => (
        <Img
          key={d.src}
          src={staticFile(d.src)}
          style={{
            position: "absolute",
            width: d.size,
            height: d.size,
            left: d.x - d.size / 2,
            top: interpolate(frame - d.delay, [0, 18], [-420, 1120 - d.size], {
              extrapolateLeft: "clamp",
              extrapolateRight: "clamp",
              easing: Easing.bounce,
            }),
          }}
        />
      ))}
      <div
        style={{
          position: "absolute",
          left: 70,
          right: 70,
          top: 300,
          textAlign: "center",
          fontFamily: FONT,
          fontWeight: 800,
          fontSize: 104,
          lineHeight: 1.05,
          color: "white",
          textShadow: "0 10px 0 rgba(27,21,48,0.3)",
          opacity: interpolate(frame, [20, 30], [0, 1], { extrapolateLeft: "clamp", extrapolateRight: "clamp" }),
          translate: interpolate(frame, [20, 30], ["0px 40px", "0px 0px"], {
            extrapolateLeft: "clamp",
            extrapolateRight: "clamp",
          }),
        }}
      >
        {title}
      </div>
    </>
  );
};

export const HookScene = Interactive.create({
  Component: HookInner,
  layout: "absolute-fill",
  schema: {
    title: { type: "string", default: "Can you grow a Moonpebble?", description: "Hook title" },
  },
});
