// Sharing a program: its link copied at once, or a dialog holding the link or
// the program as Markdown.

import { COPIED_MS } from "../config/constants.js";
import { MESSAGES } from "../config/messages.js";

// What each choice in the dialog gives to copy.
const FORMATS = Object.freeze({
  link: (link) => link,
  markdown: (link, source) => `${fenced(source)}\n\n[${MESSAGES.openInPlayground}](${link})`,
});

export function bindShare({ endpoint, limit, editor, argumentsField, copyKeys }) {
  const dialog = document.getElementById("playground-share-dialog");
  const field = document.getElementById("playground-share-text");
  const note = document.getElementById("playground-share-note");
  const copy = document.getElementById("playground-copy");
  const quick = document.getElementById("playground-copy-link");
  const choices = [...dialog.querySelectorAll(".playground-choice button")];
  let settling = 0;

  // The link to the program as it stands, or nothing when it is too long.
  function link() {
    const asked = new URLSearchParams({ code: editor.text() });
    if (argumentsField.value.trim()) asked.set("arguments", argumentsField.value.trim());
    const address = `${location.origin}${endpoint}?${asked}`;
    return address.length <= limit ? address : "";
  }

  function show(format) {
    for (const choice of choices) choice.setAttribute("aria-pressed", String(choice.value === format));
    const address = link();
    field.value = address ? FORMATS[format](address, editor.text()) : "";
    note.textContent = address ? "" : MESSAGES.shareTooLong;
    copy.disabled = !address;
  }

  function open() {
    show(choices[0].value);
    dialog.showModal();
    field.select();
  }

  async function copyLink() {
    const address = link();
    try {
      if (!address) throw new Error(MESSAGES.shareTooLong);
      await navigator.clipboard.writeText(address);
      confirmCopied();
    } catch {
      // The dialog says what is wrong, or holds the link to copy by hand.
      open();
    }
  }

  function confirmCopied() {
    const label = quick.querySelector("span");
    label.textContent = MESSAGES.linkCopied;
    clearTimeout(settling);
    settling = setTimeout(() => { label.textContent = MESSAGES.copyLink; }, COPIED_MS);
  }

  quick.addEventListener("click", copyLink);
  for (const choice of choices) choice.addEventListener("click", () => show(choice.value));
  copy.addEventListener("click", async () => {
    try {
      await navigator.clipboard.writeText(field.value);
      note.textContent = MESSAGES.copied;
    } catch {
      field.select();
      note.textContent = MESSAGES.copyByHand(copyKeys);
    }
  });
  document.getElementById("playground-link")?.addEventListener("focus", (event) => event.target.select());

  return { open };
}

// A fence longer than any run of backquotes in the program.
function fenced(source) {
  const longest = Math.max(2, ...Array.from(source.matchAll(/`+/g), ([run]) => run.length));
  const fence = "`".repeat(longest + 1);
  return `${fence}pudu\n${source.trimEnd()}\n${fence}`;
}
