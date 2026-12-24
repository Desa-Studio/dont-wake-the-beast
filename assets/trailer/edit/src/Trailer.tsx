import { AbsoluteFill, Sequence, useVideoConfig } from "remotion";
import { BEAT, type Piece, TITLE, trailer } from "./plan";
import { Shot } from "./Shot";
import { sizeFor, Words } from "./Words";

// The shots without a hit: the two quiet ones before the disaster, and the silence.
const QUIET = new Set(["A1", "A2", "A6"]);
// The biomes, two beats each.
const BIOMES = ["A9a", "A9b", "A9c", "A9d"];

export const Title: React.FC<{ width: number; top: string; frames: number }> = ({ width, top, frames }) => {
  // The name may change (V2-D04): it breaks near its middle, wherever that is.
  const words = TITLE.split(" ");
  const cut = words.reduce((best, _, i) => (Math.abs(words.slice(0, i).join(" ").length - TITLE.length / 2) < Math.abs(words.slice(0, best).join(" ").length - TITLE.length / 2) ? i : best), 1);
  const [first, second] = [words.slice(0, cut).join(" "), words.slice(cut).join(" ")];
  const size = Math.min(sizeFor(first, width * 0.86, 210), sizeFor(second, width * 0.86, 210));
  return <Words stays frames={frames} top={top} tilt={-3} lines={[{ text: first, tone: "title", size }, { text: second, tone: "gold", size: size * 1.1 }]} />;
};

const Biomes: React.FC<{ piece: Piece }> = ({ piece }) => {
  const { fps } = useVideoConfig();
  return BIOMES.map((id, i) => {
    const [from, to] = [Math.round(i * 2 * BEAT * fps), Math.round((i + 1) * 2 * BEAT * fps)];
    return (
      <Sequence key={id} name={id} from={from} durationInFrames={to - from}>
        <Shot id={id} piece={{ ...piece, frames: to - from }} hits />
      </Sequence>
    );
  });
};

export const Trailer: React.FC = () => {
  const { width, fps } = useVideoConfig();
  return (
    <AbsoluteFill style={{ background: "#000" }}>
      {trailer.map((piece) => {
        const { id, text, tone, from, frames } = piece;
        // The first words come once the picture has been seen; the title, on the second beat.
        const wait = id === "A1" ? Math.round(0.45 * fps) : tone === "title" ? Math.round(BEAT * fps) : 0;
        return (
          <Sequence key={id} name={id} from={from} durationInFrames={frames}>
            {id === "A9" ? <Biomes piece={piece} /> : <Shot id={id} piece={piece} hits={!QUIET.has(id)} />}
            {text && tone ? (
              <Sequence from={wait} durationInFrames={frames - wait}>
                {tone === "title" ? (
                  <Title width={width} top="30%" frames={frames - wait} />
                ) : (
                  <Words frames={frames - wait} top="7%" lines={[{ text, tone, size: sizeFor(text, width * 0.8, 150) }]} />
                )}
              </Sequence>
            ) : null}
          </Sequence>
        );
      })}
    </AbsoluteFill>
  );
};
