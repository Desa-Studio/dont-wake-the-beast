import { Composition } from "remotion";
import { Clip } from "./Clip";
import { clip, clipIds, FPS, lengthOf, trailer } from "./plan";
import { Trailer } from "./Trailer";

export const Root: React.FC = () => (
  <>
    <Composition id="trailer" component={Trailer} fps={FPS} width={1920} height={1080} durationInFrames={lengthOf(trailer)} />
    {clipIds.map((id) => (
      <Composition key={id} id={id} component={Clip} fps={FPS} width={1080} height={1920} durationInFrames={lengthOf(clip(id))} defaultProps={{ id }} />
    ))}
  </>
);
