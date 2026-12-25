// Bring the row of the page being read into view in the list beside it.
//
// The list scrolls on its own, so a page far down it would otherwise open with
// its row out of sight. Only the list moves; the page stays where it is.

import { CURRENT_ROW, SIDEBAR } from "./constants.js";

const sidebar = document.querySelector(SIDEBAR);
const row = sidebar?.querySelector(CURRENT_ROW);

if (row) {
  const above = row.getBoundingClientRect().top - sidebar.getBoundingClientRect().top;
  if (above > sidebar.clientHeight / 2) sidebar.scrollTop = above - sidebar.clientHeight / 3;
}
