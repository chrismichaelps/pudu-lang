<p align="center">
  <img src="public/pudu-lang-full-logo.png" alt="Pudu" width="800">
</p>

<p align="center">
  <a href="https://website-ivory-one-hyy8j9ljag.vercel.app/">Website</a> |
  <a href="https://github.com/chrismichaelps/pudu-lang/wiki/Reference-Index">Reference</a> |
  <a href="https://github.com/chrismichaelps/pudu-lang/wiki/Standard-Library">Standard library</a> |
  <a href="examples">Examples</a> |
  <a href="CONTRIBUTING.md">Contributing</a>
</p>

# Pudu

Pudu is a statically typed, expression-oriented language for services, tools, and native
applications. Failure is a value, absence is explicit, and every `match` is exhaustive.

This repository holds the compiler, the standard library, and the tooling: one `pudu` executable
that checks, runs, tests, formats, lints, documents, and bundles programs, and serves editors over
the Language Server Protocol.

> **Pudu is pre-release (0.1.5).** Programs can be interpreted or built natively, dependencies are GitHub packages or
> local directories, and the language may change before 1.0. Open work is tracked in
> [RELEASE-READINESS.md](wiki/architecture/RELEASE-READINESS.md).

## Installing a pre-release

Pre-release archives for Linux x86-64, macOS on Apple silicon, and Windows x86-64 are attached to
each [release](https://github.com/chrismichaelps/pudu-lang/releases). Each archive holds `bin/pudu`
and the standard library beside it:

```bash
tar -xzf pudu-0.1.5-darwin-arm64.tar.gz
export PATH="$PWD/pudu-0.1.5-darwin-arm64/bin:$PATH"
pudu version
```

## Building from source

Building requires GHC 9.10 or later and Cabal 3.12 or later.

```bash
git clone https://github.com/chrismichaelps/pudu-lang.git
cd pudu-lang
cabal install exe:pudu --installdir="$HOME/.local/bin" --overwrite-policy=always
```

Then create and run a project:

```bash
pudu init hello
cd hello
pudu run src/Main.pudu
pudu test
```

The installed executable carries its standard library. Editor support is `pudu lsp`, with a VS Code
extension in [`editors/vscode`](editors/vscode). macOS, Linux x86-64, and Windows x86-64 are tested.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). The engineering specification (grammar, semantics, and
design decisions) lives in [`wiki/`](wiki).

## License

Pudu is licensed under the Apache License 2.0 with an exception for compiled programs (SPDX `Apache-2.0 WITH LLVM-exception`). Native executables carry parts of Pudu's runtime; the exception lets you ship them under any terms you choose, without Pudu's license notices. See [LICENSE](LICENSE).

The editor integrations in [`editors/vscode`](editors/vscode) and [`editors/kate`](editors/kate) are MIT-licensed, so editors can adopt them into their own collections.
