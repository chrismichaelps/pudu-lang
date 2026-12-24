// Answers the search dialog away from the page's own thread.

import { INDEX_URL, PROGRAM_URL } from "./constants.js";
import { answer } from "./program.js";

const loaded = Promise.all([
  WebAssembly.compileStreaming(fetch(PROGRAM_URL)),
  fetch(INDEX_URL).then((response) => response.arrayBuffer()).then((held) => new Uint8Array(held)),
]);

self.addEventListener("message", async ({ data: { turn, query } }) => {
  try {
    const [program, index] = await loaded;
    self.postMessage({ turn, markup: answer(program, index, query) });
  } catch {
    self.postMessage({ turn, markup: "" });
  }
});
