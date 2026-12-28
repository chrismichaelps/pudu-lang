const NAV = ".code-sidebar nav";

const requests = new WeakMap();

async function load(nav) {
  const answer = await fetch(nav.dataset.tree, { headers: { Accept: "text/html" } });
  if (!answer.ok) throw new Error(`${answer.status}`);
  const page = new DOMParser().parseFromString(await answer.text(), "text/html");
  const tree = page.querySelector(".code-tree");
  if (!tree) throw new Error("no file tree");
  const open = [...nav.querySelectorAll("details[open]")].map((folder) => folder.parentElement.dataset.path);
  const current = nav.querySelector("[aria-current]")?.getAttribute("href");
  nav.replaceChildren(document.adoptNode(tree));
  open.forEach((path) => openFolder(nav, path));
  if (current) nav.querySelector(`.code-tree-link[href="${CSS.escape(current)}"]`)?.setAttribute("aria-current", "page");
}

function openFolder(nav, path) {
  nav.querySelector(`.code-tree-folder[data-path="${CSS.escape(path)}"] > details`)?.setAttribute("open", "");
}

/** Lists every file of the release in the sidebar; asked for once a page. */
export function wholeTree(nav) {
  if (!requests.has(nav)) {
    const request = load(nav);
    request.catch(() => requests.delete(nav));
    requests.set(nav, request);
  }
  return requests.get(nav);
}

/** Opens a folder in place. Without the tree, its link leads to its first file. */
export function bindSourceTree(root) {
  const nav = root.querySelector(NAV);
  if (!nav?.dataset.tree) return;
  nav.addEventListener("click", async (event) => {
    const link = event.target.closest("a.code-folder");
    if (!link || event.button !== 0 || event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return;
    event.preventDefault();
    const { path } = link.parentElement.dataset;
    try {
      await wholeTree(nav);
      openFolder(nav, path);
      nav.querySelector(`.code-tree-folder[data-path="${CSS.escape(path)}"] summary`)?.focus();
    } catch {
      location.assign(link.href);
    }
  });
}
