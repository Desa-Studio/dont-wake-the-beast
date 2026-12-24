import { Video } from "@remotion/media";
import { AbsoluteFill, Easing, interpolate, staticFile, useCurrentFrame, useVideoConfig } from "remotion";
import { type Piece, takeOf } from "./plan";

// The take of a shot, filling the picture. A short push on the cut gives each beat its hit; the quiet ones go without.
export const Shot: React.FC<{ id: string; piece: Piece; hits: boolean }> = ({ id, piece, hits }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const take = takeOf(id);
  if (!take) {
    return (
      <AbsoluteFill style={{ background: "#2a1433", color: "#fff", alignItems: "center", justifyContent: "center", fontSize: 40, padding: 80, textAlign: "center" }}>
        {`${id}: ${piece.say}`}
      </AbsoluteFill>
    );
  }
  // A take shorter than its place in the edit goes slower, never frozen.
  const rate = Math.min(1, (take.seconds * fps) / piece.frames);
  return (
    <AbsoluteFill
      style={{
        scale: hits
          ? interpolate(frame, [0, 0.22 * fps], [1.07, 1], { extrapolateRight: "clamp", easing: Easing.bezier(0.16, 1, 0.3, 1) })
          : 1,
      }}
    >
      <Video muted src={staticFile(take.file)} trimBefore={Math.round(take.from * fps)} playbackRate={rate} objectFit="cover" style={{ width: "100%", height: "100%" }} />
    </AbsoluteFill>
  );
};
