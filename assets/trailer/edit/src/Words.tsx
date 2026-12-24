// The letters of the page of the game (assets/page): Montserrat Black with a dark edge, a drop and the light from above.
import { loadFont } from "@remotion/fonts";
import { Easing, interpolate, staticFile, useCurrentFrame, useVideoConfig } from "remotion";
import type { Tone } from "./plan";

loadFont({ family: "Montserrat Black", url: staticFile("Montserrat-Black.ttf"), weight: "900" });

const EDGE = "#2a1433";
const FILLS: Record<Tone, [string, string]> = {
  gold: ["#fff3b0", "#ffb31a"],
  red: ["#ffd0c0", "#ff4a3d"],
  title: ["#ffffff", "#ffe27a"],
};
// How wide a capital is, as a share of its height.
const LETTER = 0.78;

export const sizeFor = (text: string, room: number, most: number) => Math.min(most, room / (text.length * LETTER));

const Line: React.FC<{ text: string; size: number; tone: Tone }> = ({ text, size, tone }) => {
  const [high, low] = FILLS[tone];
  const shared: React.CSSProperties = {
    fontFamily: "Montserrat Black",
    fontWeight: 900,
    fontSize: size,
    lineHeight: 1.12,
    whiteSpace: "nowrap",
    letterSpacing: size * 0.005,
  };
  const edge: React.CSSProperties = { ...shared, position: "absolute", inset: 0, color: EDGE, WebkitTextStroke: `${size * 0.27}px ${EDGE}` };
  return (
    <div style={{ position: "relative" }}>
      <div style={{ ...edge, translate: `0px ${size * 0.09}px` }}>{text}</div>
      <div style={edge}>{text}</div>
      <div style={{ ...shared, position: "relative", color: "transparent", backgroundImage: `linear-gradient(${high} 22%, ${low} 82%)`, backgroundClip: "text", WebkitBackgroundClip: "text" }}>
        {text}
      </div>
    </div>
  );
};

type Props = { lines: { text: string; tone: Tone; size: number }[]; top: string; tilt?: number; frames: number; stays?: boolean };

// Drops in with a bounce in a quarter of a second and leaves just before the cut.
export const Words: React.FC<Props> = ({ lines, top, tilt = -4, frames, stays }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const clamp = { extrapolateLeft: "clamp", extrapolateRight: "clamp" } as const;
  return (
    <div
      style={{
        position: "absolute",
        left: 0,
        right: 0,
        top,
        display: "flex",
        flexDirection: "column",
        alignItems: "center",
        rotate: `${tilt}deg`,
        scale: interpolate(frame, [0, 0.3 * fps], [0.4, 1], { ...clamp, easing: Easing.spring({ damping: 11, stiffness: 190 }) }),
        opacity: stays
          ? interpolate(frame, [0, 0.06 * fps], [0, 1], clamp)
          : interpolate(frame, [0, 0.06 * fps, frames - 0.12 * fps, frames], [0, 1, 1, 0], clamp),
      }}
    >
      {lines.map((line) => (
        <Line key={line.text} {...line} />
      ))}
    </div>
  );
};
