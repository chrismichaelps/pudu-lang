// Every diagnostic code means one thing.
//
// `E1049` once meant both "a statement ends at the line break" and "a macro
// argument is the wrong kind". A reader who looked it up was told about a
// missing line break or about a macro depending on which answer they found
// first, and nothing in the build noticed.
//
// A code reported from two modules is the signal, because two modules is how
// two meanings get in. Some codes are legitimately shared — a generic
// "expected a token" belongs to whatever is parsing — so each one is listed
// here with why. Adding a code to this list is a claim that both sites mean
// the same thing to a reader.
//
// Usage: node test/diagnostic-codes.mjs [src-directory]

import { existsSync, readdirSync, readFileSync, statSync } from "node:fs";
import { join } from "node:path";
import process from "node:process";

const root = process.argv[2] ?? (existsSync("packages/pudu/v0.1/src") ? "packages/pudu/v0.1/src" : "src");

const shared = new Map([
  ["E2001", "a second declaration of one name, from name resolution and from the templates a module declares"],
  ["E1064", "an attribute not admitted here: the parser refuses derives and attribute declarations, the checker refuses per-kind placement"],
  ["E2011", "an unresolved type, raised by resolution and matched by the removal ledger before it is rewritten to E3114"],
  ["E2013", "a name an import list asks for and the module does not export, matched by the removal ledger before it is rewritten to E3114"],
  ["E0003", "an unclosed block comment, raised by the trivia scanner and checked during REPL completion"],
  ["E1000", "the file ends before what a parser expects, from the token stream and from a callback's fallback literal"],
  ["E1001", "the generic wrong-token report, raised wherever a parser expects something"],
  ["E1032", "a function body is missing, from a declaration and from a literal"],
  ["E1040", "an unexpected token in expression position, from expression recovery and early REPL entry validation"],
  ["E1041", "a reserved keyword in expression position, from expression recovery and early REPL entry validation"],
  ["E1044", "an unknown unsafe capability, from a declaration and from an expression"],
  ["E2010", "an unresolved value name, from resolution and from its context"],
  ["E3010", "a name others can see must state its type: a binding where declarations are checked, a function or parameter where signatures are"],
  ["E3001", "the type mismatch, raised wherever two types are required to agree"],
  ["E3005", "a member the receiver does not have, from field access and from method lookup"],
  ["E3013", "an ambiguous method, from trait dispatch and from coherence"],
  ["E3063", "a foreign or callback shape its declaration does not admit, from the declaration and from a callback group's construction"],
  ["E3014", "an implementation owned by neither its trait's module nor its type's, from an authored impl and from a derive request"],
  ["E3015", "overlapping implementations, from authored impls and from generated derive heads"],
  ["E3028", "type arguments written where they cannot be carried"],
  ["E3030", "a type that cannot stand where it was written, from formation and from iteration"],
  ["E3033", "a module qualifier that exports no such member, from an expression and from a constructor pattern"],
  ["E3034", "a variant a type does not have or a named variant used as a value, from expressions and from constructor patterns"],
  ["E3091", "a derive contract violation: an invalid definition, or a request no accessible strategy serves, from definition checking, the catalogue and graph elaboration"],
  ["E3093", "a derive instantiation that cannot complete within its bounds, from residualization, field proof and coherence"],
  ["E7001", "a value of the wrong shape at run time, raised across the evaluator"],
  ["E7002", "an evaluation limit, from the loop forms and from call depth"],
  ["E7003", "a call's arity, from the evaluator and from its builtins"],
  ["E7004", "an operand outside the range its operation allows"],
  ["E7005", "a computed integer result that its declared kind cannot hold"],
  ["E7008", "await used where it cannot be, from the evaluator and from its builtins"],
  ["E7009", "an effect refused while a constant is folded, from the effects and from starting a thread"],
  ["E7010", "a decimal quotient with no exact base-ten expansion, from the interpreter and native frame emitter"],
  ["E7012", "a built-in given arguments it does not accept, from the builtins and the effects"],
  ["E7013", "a sequence pattern whose length does not match the value, from the interpreter and native body lowering"],
  ["E7017", "text carrying a nought refused at a foreign boundary, from the interpreter's bridge and native foreign call sites"],
  ["E7020", "a foreign handle result that is null"],
  ["E7021", "a foreign result that cannot acquire its ownership claim"],
  ["E7022", "a foreign call that cannot use or release the supplied handle"],
  ["E7024", "a foreign Str result that is missing, from the interpreter's bridge and native foreign call sites"],
  ["E7025", "a foreign Str result that is not UTF-8, from the interpreter's bridge and native foreign call sites"],
  ["E7028", "an invalid foreign length relative to its input buffers, from the interpreter and native foreign call sites"],
  ["E7015", "a foreign call whose library does not open or whose symbol it does not export, from the interpreter's bridge and native foreign call sites"],
  ["E7011", "a match no arm accepted, from the tree walker and from compiled bodies, which must report it alike"],
  ["W2001", "an unused import, reported by resolution and retained by lint policy and output"],
  ["W2002", "a shadowed name, reported by resolution and retained by lint policy and output"],
  ["W3001", "an unsafe operation outside an unsafe block, retained by lint policy and output"],
  ["W3002", "an unreachable statement, retained by lint policy and output"],
  ["W3003", "an unused failure channel, retained by lint policy and output"],
  ["W3004", "a computed value discarded by an expression statement, retained by lint policy and output"],
  ["W3008", "a member of a value whose type nothing states, retained by lint policy and output"],
  ["W5001", "an unreachable match arm, retained by lint policy and output"],
  ["W7027", "a resource released by teardown, retained by lint policy and output"],
  ["W7101", "a redundant Boolean comparison, reported by lint and retained by its policy registry"],
]);

const sources = [];
const walk = directory => {
  for (const entry of readdirSync(directory)) {
    const path = join(directory, entry);
    if (statSync(path).isDirectory()) walk(path);
    else if (path.endsWith(".hs")) sources.push(path);
  }
};
walk(root);

const sites = new Map();
for (const path of sources) {
  const text = readFileSync(path, "utf8");
  for (const match of text.matchAll(/"([EW]\d{4})"/g)) {
    const code = match[1];
    if (!sites.has(code)) sites.set(code, new Set());
    sites.get(code).add(path);
  }
}

const failures = [];
for (const [code, files] of [...sites].sort()) {
  if (files.size <= 1) continue;
  if (shared.has(code)) continue;
  failures.push(`${code} is reported from ${files.size} modules:\n    ${[...files].sort().join("\n    ")}`);
}

// A code that stopped being shared should stop being excused.
const stale = [...shared.keys()].filter(code => (sites.get(code)?.size ?? 0) <= 1);
for (const code of stale) {
  failures.push(`${code} is listed as shared but is reported from one module; drop it from the list`);
}

if (failures.length > 0) {
  console.error("diagnostic-codes: a code must mean one thing.\n");
  for (const failure of failures) console.error("  " + failure + "\n");
  console.error("  If both sites really mean the same thing, add the code to `shared` with why.");
  process.exit(1);
}

console.log(JSON.stringify({ codes: sites.size, shared: shared.size, sources: sources.length }));
