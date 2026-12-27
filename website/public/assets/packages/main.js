import { bindCopyButtons } from "./clipboard/copy.js";
import { bindVersionPickers } from "./install/picker.js";
import { bindSourceFilter } from "./source/filter.js";
import { bindSourceNavigation } from "./source/navigate.js";
import { bindSourceTree } from "./source/tree.js";
import "./pagination.js?v=3";
import "../docs/copy.js?v=2";

bindVersionPickers(document);
bindCopyButtons(document);
bindSourceFilter(document);
bindSourceNavigation(document);
bindSourceTree(document);
