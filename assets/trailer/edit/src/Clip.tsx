import { AbsoluteFill, Sequence, useVideoConfig } from "remotion";
import { type ClipId, clip } from "./plan";
import { Shot } from "./Shot";
import { sizeFor, Words } from "./Words";

export type ClipProps = { id: ClipId };

// A vertical clip. The words stay between 12 % and 25 % of the height: the app covers the bottom and the right side.
export const Clip: React.FC<ClipProps> = ({ id }) => {
  const { width } = useVideoConfig();
  return (
    <AbsoluteFill style={{ background: "#000" }}>
      {clip(id).map((piece) => (
        <Sequence key={piece.id} name={piece.id} from={piece.from} durationInFrames={piece.frames}>
          <Shot id={piece.id} piece={piece} hits={piece.from > 0} />
          {piece.text && piece.tone ? (
            <Words frames={piece.frames} top="13%" lines={[{ text: piece.text, tone: piece.tone, size: sizeFor(piece.text, width * 0.82, 150) }]} />
          ) : null}
        </Sequence>
      ))}
    </AbsoluteFill>
  );
};
