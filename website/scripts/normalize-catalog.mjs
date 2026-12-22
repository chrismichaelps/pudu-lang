import { readFile, readdir, writeFile } from "node:fs/promises";
import { join } from "node:path";

const args = process.argv.slice(2);

const batchNumber = (name) => name.match(/^(?:doc|api)-(\d+)\.json$/)[1];
const byBatchNumber = (left, right) => Number(batchNumber(left)) - Number(batchNumber(right));

async function inputs() {
  if (args.length === 3) {
    const [sourcePath, publicPath, targetPath] = args;
    return {
      documents: [JSON.parse(await readFile(sourcePath, "utf8"))],
      publicApis: [JSON.parse(await readFile(publicPath, "utf8"))],
      targetPath,
    };
  }
  if (args.length === 2) {
    const [directory, targetPath] = args;
    const files = await readdir(directory);
    const documents = files.filter((name) => /^doc-\d+\.json$/.test(name)).sort(byBatchNumber);
    const publicApis = files.filter((name) => /^api-\d+\.json$/.test(name)).sort(byBatchNumber);
    const documentBatches = documents.map(batchNumber).join(",");
    const publicBatches = publicApis.map(batchNumber).join(",");
    if (documents.length === 0 || documentBatches !== publicBatches) {
      throw new Error(`normalize-catalog: expected paired doc-N.json and api-N.json batches in ${directory}`);
    }
    return {
      documents: await Promise.all(documents.map(async (name) => JSON.parse(await readFile(join(directory, name), "utf8")))),
      publicApis: await Promise.all(publicApis.map(async (name) => JSON.parse(await readFile(join(directory, name), "utf8")))),
      targetPath,
    };
  }
  throw new Error(
    "usage: normalize-catalog.mjs <docs> <public-api> <target>\n" +
      "       normalize-catalog.mjs <batch-directory> <target>",
  );
}

const { documents, publicApis, targetPath } = await inputs();

for (const document of documents) {
  if (!Array.isArray(document.entries)) {
    throw new Error("pudu doc index has no entries array");
  }
}
for (const publicApi of publicApis) {
  if (!Array.isArray(publicApi.exports)) {
    throw new Error("pudu API index has no exports array");
  }
}

const versions = new Set(publicApis.map((publicApi) => publicApi.version));
if (versions.size !== 1 || typeof [...versions][0] !== "string" || [...versions][0].length === 0) {
  throw new Error(`pudu API inputs do not name one language version: ${[...versions].map(String).join(", ")}`);
}
const languageVersion = [...versions][0];

const exported = new Set(
  publicApis.flatMap((publicApi) => publicApi.exports.map((entry) => `${entry.module}\u0000${entry.name}`)),
);

const unique = new Map();
for (const document of documents) {
  for (const entry of document.entries) {
    if (![entry.module, entry.kind, entry.name].every((value) => typeof value === "string")) continue;
    if (!exported.has(`${entry.module}\u0000${entry.name}`)) continue;
    // A private template, attribute or derive can share its name with an exported declaration.
    if ((entry.template ?? entry.attribute ?? entry.derive)?.exported === false) continue;
    const lifecycle = entry.lifecycle && typeof entry.lifecycle === "object" ? entry.lifecycle : null;
    const since = lifecycle && typeof lifecycle.since === "string" ? lifecycle.since : "";
    let stability = "";
    if (lifecycle && lifecycle.stability && typeof lifecycle.stability === "object") {
      const state = lifecycle.stability.state;
      if (state === "unstable") {
        const feat = typeof lifecycle.stability.feature === "string" ? lifecycle.stability.feature : "";
        stability = feat ? `unstable (${feat})` : "unstable";
      } else if (state === "deprecated") {
        stability = "deprecated";
      }
    }
    const normalized = {
      module: entry.module,
      kind: entry.kind,
      name: entry.name,
      signature: typeof entry.signature === "string" ? entry.signature : "",
      doc: Array.isArray(entry.doc) ? entry.doc.filter((line) => typeof line === "string") : [],
      ...(since ? { since } : {}),
      ...(stability ? { stability } : {}),
    };
    const key = [normalized.module, normalized.kind, normalized.name, normalized.signature].join("\u0000");
    if (!unique.has(key)) unique.set(key, normalized);
  }
}

const entries = [...unique.values()].sort((left, right) =>
  left.module.localeCompare(right.module) ||
  left.name.localeCompare(right.name) ||
  left.kind.localeCompare(right.kind) ||
  left.signature.localeCompare(right.signature),
);

await writeFile(
  targetPath,
  JSON.stringify({ schemaVersion: 1, languageVersion, entries }) + "\n",
);
