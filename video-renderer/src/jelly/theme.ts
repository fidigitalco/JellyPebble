import { loadFont } from "@remotion/fonts";
import { staticFile } from "remotion";

// Same font as the game (Nunito, SIL OFL), ExtraBold.
export const FONT = "Nunito";
export const fontReady = loadFont({
  family: FONT,
  url: staticFile("fonts/Nunito.ttf"),
  weight: "800",
});

export const COLORS = {
  violetTop: "#8a7bff",
  violetBottom: "#4b3bc7",
  gold: "#ffc94d",
  coral: "#ff7a8a",
  mint: "#2ec4b6",
  ink: "#1b1530",
};
