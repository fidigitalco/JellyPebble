import type React from "react";
import { Easing, interpolate, Interactive, useCurrentFrame } from "remotion";
import { FONT } from "./theme";

// A headline that pops in at the top safe zone of an Instagram story.
const CaptionInner = ({
  children,
  style,
}: {
  readonly children: React.ReactNode;
  readonly style: React.CSSProperties;
}) => {
  const frame = useCurrentFrame();
  return (
    <div
      style={{
        position: "absolute",
        left: 60,
        right: 60,
        top: 270,
        textAlign: "center",
        fontFamily: FONT,
        fontWeight: 800,
        fontSize: 84,
        lineHeight: 1.1,
        color: "white",
        textShadow: "0 8px 0 rgba(27,21,48,0.28)",
        scale: interpolate(frame, [0, 9], [0.6, 1], {
          extrapolateLeft: "clamp",
          extrapolateRight: "clamp",
          easing: Easing.bezier(0.34, 1.56, 0.64, 1),
          output: "perceptual-scale",
        }),
        opacity: interpolate(frame, [0, 5], [0, 1], { extrapolateRight: "clamp" }),
        ...style,
      }}
    >
      {children}
    </div>
  );
};

export const Caption = Interactive.create({
  Component: CaptionInner,
  layout: "none",
  schema: {
    ...Interactive.textSchema,
    ...Interactive.childrenSchema,
  },
});
