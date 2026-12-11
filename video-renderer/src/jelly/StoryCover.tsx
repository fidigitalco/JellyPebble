import { Img, Interactive, staticFile } from "remotion";
import { Backdrop } from "./Backdrop";
import { COLORS, FONT } from "./theme";

// Static story cover, 1080x1920.
const CoverInner = ({ headline, tagline, cta }: { readonly headline: string; readonly tagline: string; readonly cta: string }) => (
  <>
    <Backdrop />
    <div
      style={{
        position: "absolute",
        inset: 0,
        display: "flex",
        flexDirection: "column",
        alignItems: "center",
        fontFamily: FONT,
        fontWeight: 800,
        color: "white",
        textAlign: "center",
      }}
    >
      <div style={{ marginTop: 300, fontSize: 92, lineHeight: 1.05, padding: "0 70px", textShadow: "0 10px 0 rgba(27,21,48,0.3)" }}>
        {headline}
      </div>
      <div style={{ position: "relative", width: 1080, height: 820, marginTop: 30 }}>
        <Img src={staticFile("pebbles/p1.png")} style={{ position: "absolute", width: 420, height: 420, left: 110, top: 330 }} />
        <Img src={staticFile("pebbles/p6.png")} style={{ position: "absolute", width: 320, height: 320, left: 640, top: 430 }} />
        <Img src={staticFile("pebbles/p3.png")} style={{ position: "absolute", width: 240, height: 240, left: 470, top: 210 }} />
        <Img src={staticFile("pebbles/p10.png")} style={{ position: "absolute", width: 300, height: 300, left: 700, top: 60 }} />
        <Img src={staticFile("pebbles/p5.png")} style={{ position: "absolute", width: 200, height: 200, left: 150, top: 90 }} />
      </div>
      <div style={{ fontSize: 140, lineHeight: 1, textShadow: "0 10px 0 rgba(27,21,48,0.3)" }}>
        <span style={{ color: COLORS.gold }}>Jelly</span>Pebble
      </div>
      <div style={{ fontSize: 60, marginTop: 24, opacity: 0.92 }}>{tagline}</div>
      {cta && <div
        style={{
          marginTop: 50,
          fontSize: 46,
          background: "white",
          color: COLORS.violetBottom,
          padding: "24px 50px",
          borderRadius: 60,
        }}
      >
        {cta}
      </div>}
    </div>
  </>
);

export const StoryCover = Interactive.create({
  Component: CoverInner,
  layout: "absolute-fill",
  schema: {
    headline: { type: "string", default: "Can you grow a Moonpebble?", description: "Headline" },
    tagline: { type: "string", default: "Drop · Merge · Grow", description: "Tagline" },
    cta: { type: "string", default: "", description: "Call to action (empty = hidden)" },
  },
});
