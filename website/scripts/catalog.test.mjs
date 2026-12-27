// The catalogue is assembled from compiler batches, so the normalizer has to
// prove the merge rather than trust it: a dropped batch looks like a smaller
// library, and a duplicate looks like a declaration the compiler changed.
import assert from "node:assert/strict";
import { execFileSync, spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";

const normalizer = fileURLToPath(new URL("./normalize-catalog.mjs", import.meta.url));

const write = (path, value) => writeFileSync(path, JSON.stringify(value));

const declaration = (module, name, overrides = {}) => ({
  module,
  kind: "fn",
  name,
  signature: `fn ${name}()`,
  doc: [name],
  ...overrides,
});

test("batch mode merges, filters, deduplicates, and sorts every declaration", (t) => {
  const directory = mkdtempSync(join(tmpdir(), "pudu-catalog-"));
  t.after(() => rmSync(directory, { recursive: true, force: true }));

  write(join(directory, "doc-1.json"), {
    entries: [
      declaration("Std.B", "b"),
      declaration("Std.A", "a"),
      declaration("Std.Hidden", "hidden"),
      declaration("Std.A", "a", { kind: "template", template: { exported: false } }),
      declaration("Std.B", "Kept", { kind: "template", signature: "template Kept[T, K]", template: { exported: true } }),
    ],
  });
  write(join(directory, "api-1.json"), {
    schema: 2,
    version: "0.1.3",
    exports: [
      { module: "Std.B", name: "b" },
      { module: "Std.A", name: "a" },
      { module: "Std.B", name: "Kept" },
    ],
  });
  write(join(directory, "doc-2.json"), {
    entries: [
      declaration("Std.A", "a", { doc: ["the duplicate must not win"] }),
      declaration("Std.C", "c", {
        kind: "type",
        signature: "",
        lifecycle: { since: "0.1.4", stability: { state: "unstable", feature: "catalog" } },
      }),
    ],
  });
  write(join(directory, "api-2.json"), {
    schema: 2,
    version: "0.1.3",
    exports: [{ module: "Std.C", name: "c" }],
  });

  const target = join(directory, "api.json");
  execFileSync(process.execPath, [normalizer, directory, target]);

  const catalogue = JSON.parse(readFileSync(target, "utf8"));
  assert.equal(catalogue.schemaVersion, 1);
  assert.equal(catalogue.languageVersion, "0.1.3");
  assert.deepEqual(
    catalogue.entries.map(({ module, name }) => [module, name]),
    [
      ["Std.A", "a"],
      ["Std.B", "b"],
      ["Std.B", "Kept"],
      ["Std.C", "c"],
    ],
  );
  assert.deepEqual(catalogue.entries[0].doc, ["a"]);
  assert.equal(catalogue.entries[2].signature, "template Kept[T, K]");
  assert.equal(catalogue.entries[3].since, "0.1.4");
  assert.equal(catalogue.entries[3].stability, "unstable (catalog)");
});

test("batches from different compiler versions are refused", (t) => {
  const directory = mkdtempSync(join(tmpdir(), "pudu-catalog-"));
  t.after(() => rmSync(directory, { recursive: true, force: true }));

  for (const [batch, version] of [[1, "0.1.3"], [2, "0.1.4"]]) {
    write(join(directory, `doc-${batch}.json`), { entries: [] });
    write(join(directory, `api-${batch}.json`), { schema: 2, version, exports: [] });
  }

  const result = spawnSync(process.execPath, [normalizer, directory, join(directory, "api.json")], {
    encoding: "utf8",
  });
  assert.notEqual(result.status, 0);
  assert.match(result.stderr, /do not name one language version/);
});

test("an unpaired batch is refused rather than silently dropped", (t) => {
  const directory = mkdtempSync(join(tmpdir(), "pudu-catalog-"));
  t.after(() => rmSync(directory, { recursive: true, force: true }));

  write(join(directory, "doc-1.json"), { entries: [] });
  write(join(directory, "api-1.json"), { schema: 2, version: "0.1.3", exports: [] });
  write(join(directory, "doc-2.json"), { entries: [] });

  const result = spawnSync(process.execPath, [normalizer, directory, join(directory, "api.json")], {
    encoding: "utf8",
  });
  assert.notEqual(result.status, 0);
  assert.match(result.stderr, /expected paired doc-N\.json and api-N\.json batches/);
});

test("the single-pair interface still serves package catalogues", (t) => {
  const directory = mkdtempSync(join(tmpdir(), "pudu-catalog-"));
  t.after(() => rmSync(directory, { recursive: true, force: true }));

  const docs = join(directory, "doc.json");
  const publicApi = join(directory, "api.json");
  const target = join(directory, "catalogue.json");
  write(docs, { entries: [declaration("Pkg.Mod", "run")] });
  write(publicApi, { schema: 2, version: "0.1.3", exports: [{ module: "Pkg.Mod", name: "run" }] });

  execFileSync(process.execPath, [normalizer, docs, publicApi, target]);

  const catalogue = JSON.parse(readFileSync(target, "utf8"));
  assert.equal(catalogue.languageVersion, "0.1.3");
  assert.deepEqual(catalogue.entries.map(({ module, name }) => [module, name]), [["Pkg.Mod", "run"]]);
});
