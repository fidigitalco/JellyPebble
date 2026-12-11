import { AbsoluteFill, useCurrentFrame } from "remotion";
import { COLORS } from "./theme";

// Brand gradient with slowly drifting soft circles (same look as the app icon).
export const Backdrop: React.FC = () => {
  const frame = useCurrentFrame();
  const blobs = [
    { x: 140, y: 260, r: 170, s: 0.6 },
    { x: 960, y: 520, r: 110, s: -0.8 },
    { x: 80, y: 1320, r: 140, s: 0.5 },
    { x: 990, y: 1650, r: 190, s: -0.4 },
  ];
  return (
    <AbsoluteFill
      style={{
        background: `linear-gradient(180deg, ${COLORS.violetTop} 0%, ${COLORS.violetBottom} 100%)`,
      }}
    >
      {blobs.map((b, i) => (
        <div
          key={i}
          style={{
            position: "absolute",
            left: b.x - b.r,
            top: b.y - b.r + Math.sin((frame / 30) * b.s + i) * 24,
            width: b.r * 2,
            height: b.r * 2,
            borderRadius: "50%",
            background: "rgba(255,255,255,0.08)",
          }}
        />
      ))}
    </AbsoluteFill>
  );
};
