// What to put on the screen and when: the shots of shots.json and the takes that film/takes.py found in the recordings.
// edit.sh copies both files here.
import shots from "./shots.json";
import takes from "./takes.json";

export const FPS = 60;

export type Tone = "gold" | "red" | "title";
export type Take = { file: string; from: number; seconds: number; width: number; height: number };
export type Piece = { id: string; text?: string; tone?: Tone; say: string; from: number; frames: number };

export const TITLE = shots.title;

const byId = takes as Record<string, Take>;
export const takeOf = (id: string): Take | undefined => byId[id];

// The frame each length ends on is rounded from the start, so that no rounding adds up along the way.
const inFrames = (list: { id: string; seconds: number; text?: string; tone?: string; say: string }[]): Piece[] => {
  let at = 0;
  return list.map(({ seconds, tone, ...rest }) => {
    const from = Math.round(at * FPS);
    at += seconds;
    return { ...rest, tone: tone as Tone | undefined, from, frames: Math.round(at * FPS) - from };
  });
};

export const BEAT = 60 / shots.bpm;
export const trailer = inFrames(shots.trailer.map((shot) => ({ ...shot, seconds: shot.beats * BEAT })));

export type ClipId = keyof typeof shots.clips;
export const clipIds = Object.keys(shots.clips) as ClipId[];
export const clip = (id: ClipId): Piece[] => inFrames(shots.clips[id].shots.map((shot) => ({ ...shot, id: `${id}${shot.id}` })));

export const lengthOf = (pieces: Piece[]): number => pieces.reduce((sum, piece) => sum + piece.frames, 0);
