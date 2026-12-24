// Runs the search program, compiled from Pudu, for one question.
//
// Every question gets an instance of its own, so its memory is given back
// whole when the answer has been read.

import { STANDARD_OUTPUT } from "./constants.js";

const encoder = new TextEncoder();

// Copies bytes into the instance and answers where they are. Reserving may
// move the memory, so it is read afterwards.
function place({ host_reserve, memory }, bytes) {
  const at = host_reserve(bytes.length);
  new Uint8Array(memory.buffer, at, bytes.length).set(bytes);
  return at;
}

// The markup of the matches for `query`.
export function answer(program, index, query) {
  const question = encoder.encode(`${query.replace(/[\r\n]/g, " ")}\n`);
  const pieces = [];
  const { exports } = new WebAssembly.Instance(program, {
    host: {
      write(descriptor, from, count) {
        if (descriptor === STANDARD_OUTPUT) pieces.push(new Uint8Array(exports.memory.buffer, from, count).slice());
      },
    },
  });
  const status = exports.host_run(place(exports, question), question.length, place(exports, index), index.length);
  if (status !== 0) throw new Error(`the search program stopped with status ${status}`);
  const decoder = new TextDecoder();
  return pieces.map((piece) => decoder.decode(piece, { stream: true })).join("");
}
