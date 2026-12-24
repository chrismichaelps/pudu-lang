// What the search dialog and the worker behind it share.

export const DIALOG_SELECTOR = "#finder";
export const OPENER_SELECTOR = "[data-finder-open]";
export const OPTION_SELECTOR = "[role=option]";

// The search program and the index it reads, beside this version's scripts.
export const PROGRAM_URL = new URL("../search.wasm", import.meta.url);
export const INDEX_URL = new URL("../search-index.txt", import.meta.url);
export const WORKER_URL = new URL("./worker.js", import.meta.url);

// The descriptor a program writes its answer to.
export const STANDARD_OUTPUT = 1;

// Shown when the program could not be loaded; the form still searches.
export const UNAVAILABLE = '<p class="finder-none" role="status">Press Enter to search.</p>';
