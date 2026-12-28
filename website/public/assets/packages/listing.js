// The package listings: more rows as the reader nears the end, and a topic's
// projects in place of the ones shown, without leaving the page.

import { bindAvatars } from "./avatars.js";
import { bindPagination } from "./pagination.js";

const TOPICS_SELECTOR = ".package-topics";
const TOPIC_SELECTOR = "a[data-topic]";
const RESULTS_SELECTOR = "[data-results]";

const topics = document.querySelector(TOPICS_SELECTOR);
const results = document.querySelector(RESULTS_SELECTOR);
if (topics && results) bindTopics();

function bindTopics() {
  let asked = null;

  function mark(address) {
    for (const link of topics.querySelectorAll(TOPIC_SELECTOR)) {
      if (link.href === address) link.setAttribute("aria-current", "true");
      else link.removeAttribute("aria-current");
    }
  }

  // Shows the listing at an address. Any failure leaves the browser to open it.
  async function show(address) {
    asked?.abort();
    const turn = new AbortController();
    asked = turn;
    results.setAttribute("aria-busy", "true");
    try {
      const response = await fetch(address, { headers: { Accept: "text/html" }, signal: turn.signal });
      if (!response.ok) throw new Error(`Listing ${response.status}`);
      const page = new DOMParser().parseFromString(await response.text(), "text/html");
      const found = page.querySelector(RESULTS_SELECTOR);
      if (!found) throw new Error("No listing in the page");
      results.replaceChildren(...found.childNodes);
      document.title = page.title;
      mark(address);
      bindAvatars(results);
      bindPagination(results);
      results.removeAttribute("aria-busy");
    } catch {
      if (!turn.signal.aborted) location.assign(address);
    }
  }

  topics.addEventListener("click", (event) => {
    const link = event.target.closest(TOPIC_SELECTOR);
    if (!link || event.metaKey || event.ctrlKey || event.shiftKey) return;
    event.preventDefault();
    if (link.href === location.href) return;
    history.pushState(null, "", link.href);
    show(link.href);
  });
  addEventListener("popstate", () => show(location.href));
}
