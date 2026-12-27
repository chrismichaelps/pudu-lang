#!/usr/bin/env python3
"""End-to-end checks of `pudu` packages through git and a stand-in GitHub.

Packages live in bare git repositories under a temporary directory, reached as
`PUDU_GITHUB_URL=file://…/github`, so resolution, fetching, and releases run
real git. A stand-in for the GitHub REST API (`PUDU_GITHUB_API`) answers what
`pudu login`, `pudu release`, `pudu search`, and the website's package
snapshot ask: the account behind a token, repository topics, releases, search
by topic, tags, file contents, commits, and commit archives.

    python3 test/package-registry.py --pudu "$(cabal list-bin exe:pudu)"
"""

import argparse
import base64
import hashlib
import http.server
import json
import os
import pathlib
import shutil
import socket
import subprocess
import sys
import tempfile
import threading
import urllib.parse

import package_workspace
import test_memory

ROOT = pathlib.Path(__file__).resolve().parent.parent
FAILURES = []
TOKENS = {"gho_alice": "alice", "gho_bob": "bob"}
AVATAR_PNG = base64.b64decode("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+/aXcAAAAASUVORK5CYII=")


def check(name, condition, detail=""):
    print(("ok    " if condition else "FAIL  ") + name)
    if not condition:
        FAILURES.append(name)
        if detail:
            print("      " + str(detail).replace("\n", "\n      "))


def free_port():
    with socket.socket() as probe:
        probe.bind(("127.0.0.1", 0))
        return probe.getsockname()[1]


def write(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text)


class GitHub(http.server.BaseHTTPRequestHandler):
    """The part of the GitHub REST API that pudu and the website use."""

    root = None
    topics = {}
    releases = {}
    seen = []

    def log_message(self, *_):
        pass

    def answer(self, status, body, kind="application/json"):
        data = body if isinstance(body, bytes) else json.dumps(body).encode()
        if self.command == "GET" and status == 200 and kind == "application/json":
            etag = '"' + hashlib.sha1(data).hexdigest() + '"'
            if self.headers.get("If-None-Match") == etag:
                GitHub.seen.append(("304", self.path))
                self.send_response(304)
                self.send_header("ETag", etag)
                self.end_headers()
                return
            self.send_response(status)
            self.send_header("ETag", etag)
            self.send_header("X-RateLimit-Remaining", "4000")
        else:
            self.send_response(status)
        self.send_header("Content-Type", kind)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def login(self):
        header = self.headers.get("Authorization", "")
        return TOKENS.get(header[len("Bearer "):]) if header.startswith("Bearer ") else None

    def bare(self, owner, name):
        path = GitHub.root / owner / name
        return path if path.is_dir() else None

    def git(self, bare, *args):
        return subprocess.run(["git", "--git-dir", str(bare), *args], capture_output=True)

    def repository(self, owner, name):
        return {
            "name": name, "full_name": f"{owner}/{name}", "owner": {"login": owner}, "private": False, "archived": False,
            "description": "From GitHub", "topics": GitHub.topics.get((owner, name), []), "html_url": f"https://github.com/{owner}/{name}",
            "stargazers_count": 7, "forks_count": 1, "open_issues_count": 2, "created_at": "2026-09-01T00:00:00Z",
            "license": {"spdx_id": "MIT"},
        }

    def body(self):
        length = int(self.headers.get("Content-Length", "0"))
        return json.loads(self.rfile.read(length) or b"{}")

    def do_PUT(self):
        parts = urllib.parse.urlparse(self.path).path.strip("/").split("/")
        if len(parts) == 4 and parts[0] == "repos" and parts[3] == "topics":
            if self.login() != parts[1]:
                return self.answer(403, {"message": "Must have admin rights to Repository."})
            GitHub.topics[(parts[1], parts[2])] = self.body()["names"]
            return self.answer(200, {"names": GitHub.topics[(parts[1], parts[2])]})
        self.answer(404, {"message": "Not Found"})

    def do_POST(self):
        parts = urllib.parse.urlparse(self.path).path.strip("/").split("/")
        if len(parts) == 4 and parts[0] == "repos" and parts[3] == "releases":
            if self.login() != parts[1]:
                return self.answer(403, {"message": "Resource not accessible"})
            wanted = self.body()
            listed = GitHub.releases.setdefault((parts[1], parts[2]), [])
            if any(r["tag_name"] == wanted["tag_name"] for r in listed):
                return self.answer(422, {"message": "Validation Failed"})
            listed.append({"tag_name": wanted["tag_name"], "name": wanted.get("name", ""), "body": wanted.get("body", ""), "published_at": "2026-09-20T12:00:00Z", "author": {"login": parts[1]}})
            return self.answer(201, listed[-1])
        self.answer(404, {"message": "Not Found"})

    def do_GET(self):
        GitHub.seen.append(("GET", self.path))
        parsed = urllib.parse.urlparse(self.path)
        query = urllib.parse.parse_qs(parsed.query)
        parts = parsed.path.strip("/").split("/")
        page = int(query.get("page", ["1"])[0])
        if parsed.path == "/avatar.png":
            self.send_response(200)
            self.send_header("Content-Type", "image/png")
            self.send_header("Content-Length", str(len(AVATAR_PNG)))
            self.end_headers()
            return self.wfile.write(AVATAR_PNG)
        if parsed.path == "/user":
            login = self.login()
            return self.answer(200, {"login": login}) if login else self.answer(401, {"message": "Bad credentials"})
        if parts[0] == "users" and len(parts) == 2:
            return self.answer(200, {"login": parts[1], "name": parts[1].title(), "avatar_url": f"http://127.0.0.1:{self.server.server_port}/avatar.png", "html_url": f"https://github.com/{parts[1]}", "type": "User"})
        if parsed.path == "/search/repositories":
            words = query.get("q", [""])[0].split()
            topic = next((w.split(":", 1)[1] for w in words if w.startswith("topic:")), None)
            created = next((w.split(":", 1)[1].split("..") for w in words if w.startswith("created:")), None)
            rest = [w for w in words if not w.startswith("topic:") and not w.startswith("created:")]
            found = [self.repository(o, n) for (o, n), names in sorted(GitHub.topics.items()) if topic in names and all(w in n for w in rest)]
            if created:
                found = [r for r in found if created[0] <= r["created_at"][:10] <= created[1]]
            return self.answer(200, {"total_count": len(found), "items": found if page == 1 else []})
        if parts[0] != "repos" or len(parts) < 3:
            return self.answer(404, {"message": "Not Found"})
        owner, name = parts[1], parts[2]
        bare = self.bare(owner, name)
        if bare is None:
            return self.answer(404, {"message": "Not Found"})
        if len(parts) == 4 and parts[3] == "topics":
            return self.answer(200, {"names": GitHub.topics.get((owner, name), [])})
        if len(parts) == 4 and parts[3] == "releases":
            return self.answer(200, GitHub.releases.get((owner, name), []) if page == 1 else [])
        if len(parts) == 4 and parts[3] == "issues":
            issues = [
                {"number": 42, "title": "Preserve escaped keys", "body": "An issue body.", "user": {"login": "reader"}, "state": "open", "created_at": "2026-09-20T00:00:00Z", "updated_at": "2026-09-21T00:00:00Z", "comments": 2, "labels": [{"name": "bug"}]},
                {"number": 56, "title": "A pull request", "pull_request": {"url": "ignored"}, "state": "open"},
            ]
            return self.answer(200, issues if page == 1 else [])
        if len(parts) == 4 and parts[3] == "pulls":
            pulls = [{"number": 56, "title": "Add streaming decoder", "body": "A contribution body.", "user": {"login": "helper"}, "state": "closed", "merged_at": "2026-09-22T00:00:00Z", "created_at": "2026-09-20T00:00:00Z", "updated_at": "2026-09-22T00:00:00Z", "comments": 1, "labels": [], "draft": False}]
            return self.answer(200, pulls if page == 1 else [])
        if len(parts) == 4 and parts[3] == "tags":
            done = self.git(bare, "for-each-ref", "refs/tags", "--format=%(refname:strip=2) %(objectname) %(*objectname)")
            tags = []
            for line in done.stdout.decode().splitlines():
                fields = line.split()
                tags.append({"name": fields[0], "commit": {"sha": fields[2] if len(fields) > 2 else fields[1]}})
            return self.answer(200, tags if page == 1 else [])
        if len(parts) >= 5 and parts[3] == "contents":
            ref = query.get("ref", ["HEAD"])[0]
            done = self.git(bare, "show", f"{ref}:{'/'.join(parts[4:])}")
            return self.answer(200, {"content": base64.b64encode(done.stdout).decode(), "encoding": "base64"}) if done.returncode == 0 else self.answer(404, {"message": "Not Found"})
        if len(parts) == 5 and parts[3] == "commits":
            done = self.git(bare, "log", "-1", "--format=%cI", parts[4])
            return self.answer(200, {"sha": parts[4], "commit": {"committer": {"date": done.stdout.decode().strip()}}})
        if len(parts) == 5 and parts[3] == "tarball":
            done = self.git(bare, "archive", "--format=tar.gz", f"--prefix={owner}-{name}-{parts[4][:7]}/", parts[4])
            return self.answer(200, done.stdout, "application/x-gzip") if done.returncode == 0 else self.answer(404, {"message": "Not Found"})
        self.answer(404, {"message": "Not Found"})


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--pudu", required=True)
    parser.add_argument("--keep", action="store_true", help="keep the working directory")
    parser.add_argument("--snapshot", help="also write the website's package data here")
    arguments = parser.parse_args()
    pudu = os.path.abspath(arguments.pudu)
    work = pathlib.Path(tempfile.mkdtemp(prefix="pudu-packages-e2e-"))
    GitHub.root = work / "github"
    port = free_port()
    api = f"http://127.0.0.1:{port}"
    environment = dict(
        os.environ, PUDU_HOME=str(work / "home"), PUDU_GITHUB_URL=f"file://{GitHub.root}", PUDU_GITHUB_API=api, NO_COLOR="1",
        GIT_AUTHOR_NAME="a", GIT_AUTHOR_EMAIL="a@b", GIT_COMMITTER_NAME="a", GIT_COMMITTER_EMAIL="a@b",
    )
    for name in ["PUDU_TOKEN", "PUDU_MIN_RELEASE_AGE", "PUDU_GITHUB_CLIENT_ID", "GITHUB_TOKEN"]:
        environment.pop(name, None)
    server = http.server.ThreadingHTTPServer(("127.0.0.1", port), GitHub)
    threading.Thread(target=server.serve_forever, daemon=True).start()

    def run(args, cwd, extra=None):
        env = dict(environment, **(extra or {}))
        done = subprocess.run([pudu] + args, cwd=cwd, env=env, capture_output=True, text=True, timeout=300)
        return done.returncode, done.stdout + done.stderr

    def git(cwd, *args):
        return subprocess.run(["git", *args], cwd=cwd, env=environment, capture_output=True, text=True, check=True).stdout.strip()

    def repository(owner, name):
        bare = GitHub.root / owner / name
        bare.parent.mkdir(parents=True, exist_ok=True)
        subprocess.run(["git", "init", "-q", "--bare", "-b", "main", str(bare)], check=True)
        clone = work / "clones" / name
        clone.mkdir(parents=True)
        git(clone, "init", "-q", "-b", "main")
        git(clone, "remote", "add", "origin", str(bare))
        return clone

    def library(root, version, name="@alice/json-kit"):
        write(root / "pudu.toml", f'[package]\nname = "{name}"\nversion = "{version}"\ndescription = "JSON helpers"\nkeywords = ["json"]\n')
        write(root / "src" / "JsonKit" / "Parse.pudu", "module JsonKit.Parse\n\n/// The number one, parsed.\nexport fn one() -> Int {\n  1\n}\n")
        write(root / "README.md", "# Json Kit\n\nParse and build JSON values.\n")
        git(root, "add", "-A")
        git(root, "commit", "-qm", f"version {version}")
        git(root, "push", "-q", "origin", "main")

    try:
        lib = repository("alice", "json-kit")
        library(lib, "1.0.0")
        code, out = run(["release", "1.0.0"], lib)
        check("release without a login tags and pushes, and says how to be listed", code == 0 and "tagged v1.0.0" in out and "pudu login" in out, out)
        code, out = run(["login", "--token", "gho_alice"], lib)
        check("login stores a GitHub token", code == 0 and "signed in to GitHub as @alice" in out, out)
        mode = oct((work / "home" / "credentials.toml").stat().st_mode & 0o777)
        check("the credentials file is private to its owner", mode == "0o600", mode)
        code, out = run(["whoami"], lib)
        check("whoami names the GitHub account", code == 0 and "@alice" in out, out)
        library(lib, "1.0.1")
        code, out = run(["release", "1.0.1", "--notes", "README.md"], lib)
        check("release creates the GitHub release and lists the package by topic", code == 0 and "created the GitHub release v1.0.1" in out and "pudu-package" in out, out)
        check("the repository carries the package topic", "pudu-package" in GitHub.topics.get(("alice", "json-kit"), []))
        code, out = run(["release", "1.0.1"], lib)
        check("releasing the same version again changes nothing", code == 0 and "created the GitHub release" not in out, out)
        manifest = (lib / "pudu.toml").read_text()
        (lib / "pudu.toml").write_text(manifest.replace('version = "1.0.1"', 'version = "1.0.2"'))
        code, out = run(["release", "1.0.2"], lib)
        check("a release refuses a working tree with changes", code != 0 and "not committed" in out, out)
        (lib / "pudu.toml").write_text(manifest)
        (lib / "pudu.toml").write_text(manifest + '\n[dependencies]\nnear = { path = "../near" }\n')
        git(lib, "commit", "-qam", "depend on a directory")
        code, out = run(["release", "1.0.1"], lib)
        check("a release that depends on a directory is refused by name", code != 0 and "@owner/repo" in out and "near" in out, out)
        git(lib, "reset", "-q", "--hard", "HEAD~1")
        code, out = run(["search", "json"], lib)
        check("search finds the package by its topic", code == 0 and "@alice/json-kit" in out, out)
        GitHub.seen.clear()
        code, out = run(["search"], lib)
        check("search without a query is refused before contacting GitHub", code != 0 and "no query given" in out and not GitHub.seen, out)
        GitHub.seen.clear()
        code, out = run(["search", ""], lib)
        check("search with an empty query is refused before contacting GitHub", code != 0 and "no query given" in out and not GitHub.seen, out)

        app = work / "app"
        write(app / "pudu.toml", '[package]\nname = "app"\n')
        write(app / "src" / "Main.pudu", "module Main\n\nimport JsonKit.Parse as Parse\n\nexport fn main() -> Int {\n  Parse.one() - 1\n}\n")
        subprocess.run(["git", "-C", str(GitHub.root / "alice" / "json-kit"), "tag", "-f", "v9.9.9", git(lib, "rev-parse", "HEAD")], check=True, capture_output=True)
        code, out = run(["install", "@alice/json-kit"], app, {"PUDU_MIN_RELEASE_AGE": "999999"})
        check("a release younger than the minimum age is not chosen by a range", code != 0 and "minimum release age" in out, out)
        code, out = run(["install", "@alice/json-kit"], app, {"PUDU_MIN_RELEASE_AGE": "0"})
        check("a tag whose manifest gives another version is not a release", code == 0 and "+ @alice/json-kit 1.0.1" in out, out)
        lock = (app / "pudu.lock").read_text()
        check("the lock pins the repository commit and the tree digest", "github+file://" in lock and "#" in lock and 'checksum = "sha256:' in lock, lock)
        check("the manifest gains a caret requirement", '"@alice/json-kit" = "^1.0.1"' in (app / "pudu.toml").read_text())
        code, out = run(["run", "src/Main.pudu"], app)
        check("the installed module is imported by its name", code == 0, out)

        hidden = GitHub.root / "alice" / "json-kit.away"
        (GitHub.root / "alice" / "json-kit").rename(hidden)
        code, out = run(["install", "--verbose"], app)
        check("a lock and a warm cache install while GitHub is unreachable", code == 0 and "Already up to date" in out and "fetching" not in out, out)
        shutil.rmtree(app / "deps")
        code, out = run(["install", "--offline"], app)
        check("--offline restores deps/ from the cache", code == 0 and (app / "deps" / "@alice" / "json-kit" / "pudu.toml").exists(), out)
        hidden.rename(GitHub.root / "alice" / "json-kit")

        locked_commit = lock.split("#")[1].split('"')[0]
        write(lib / "src" / "JsonKit" / "Parse.pudu", "module JsonKit.Parse\n\nexport fn one() -> Int {\n  2\n}\n")
        git(lib, "commit", "-qam", "moved")
        git(lib, "tag", "-f", "v1.0.1")
        git(lib, "push", "-q", "-f", "origin", "main", "v1.0.1")
        shutil.rmtree(app / "deps")
        code, out = run(["install"], app)
        installed = (app / "deps" / "@alice" / "json-kit" / "src" / "JsonKit" / "Parse.pudu")
        check("a force-moved tag changes no locked build", code == 0 and locked_commit in (app / "pudu.lock").read_text() and installed.exists() and "  1\n" in installed.read_text(), out)

        git(lib, "reset", "-q", "--hard", "HEAD~1")
        git(lib, "push", "-q", "-f", "origin", "main")
        library(lib, "1.1.0")
        run(["release", "1.1.0"], lib)
        library(lib, "2.0.0")
        run(["release", "2.0.0"], lib)
        code, out = run(["update"], app, {"PUDU_MIN_RELEASE_AGE": "0"})
        check("update stays within the requirement", code == 0 and "1.0.1 → 1.1.0" in out, out)
        code, out = run(["upgrade"], app, {"PUDU_MIN_RELEASE_AGE": "0"})
        check("upgrade raises the requirement and names the major version", code == 0 and "a new major version" in out and '"^2.0.0"' in (app / "pudu.toml").read_text(), out)
        git(lib, "push", "-q", "origin", ":refs/tags/v2.0.0")
        shutil.rmtree(work / "home" / "cache" / "trees")
        shutil.rmtree(app / "deps")
        code, out = run(["install"], app)
        check("a deleted tag still installs from the lock and the cached clone", code == 0 and (app / "deps" / "@alice" / "json-kit").exists(), out)
        fresh = work / "fresh"
        write(fresh / "pudu.toml", '[package]\nname = "fresh"\n')
        code, out = run(["install", "@alice/json-kit"], fresh, {"PUDU_MIN_RELEASE_AGE": "0"})
        check("a new resolution does not choose a deleted tag", code == 0 and "+ @alice/json-kit 1.1.0" in out, out)
        code, out = run(["install", "@alice/json-kt"], fresh, {"PUDU_MIN_RELEASE_AGE": "0"})
        check("a repository that does not exist is named in the error", code != 0 and "json-kt" in out and "not a repository" in out, out)

        checkouts = work / "home" / "cache" / "trees"
        for parse in checkouts.glob("*/*/src/JsonKit/Parse.pudu"):
            parse.write_text(parse.read_text() + "// injected\n")
        shutil.rmtree(app / "deps")
        code, out = run(["install"], app)
        check("a damaged cached checkout is refused", code != 0 and "pudu.lock records" in out, out)
        shutil.rmtree(checkouts)

        extra = repository("alice", "json-kit-extra")
        write(extra / ".gitignore", "deps/\n")
        write(extra / "pudu.toml", '[package]\nname = "@alice/json-kit-extra"\nversion = "0.1.0"\ndescription = "JSON helpers, wrapped"\nkeywords = ["json"]\n')
        write(extra / "src" / "JsonKitExtra" / "Wrap.pudu", "module JsonKitExtra.Wrap\n\nimport JsonKit.Parse as Parse\n\n/// The number one, wrapped.\nexport fn wrapped() -> Int {\n  Parse.one()\n}\n")
        write(extra / "README.md", "# Json Kit Extra\n\nWrap JSON helpers.\n")
        code, out = run(["install", "@alice/json-kit"], extra, {"PUDU_MIN_RELEASE_AGE": "0"})
        check("the fixture package installs the dependency it wraps", code == 0 and (extra / "pudu.lock").exists(), out)
        git(extra, "add", "-A")
        git(extra, "commit", "-qm", "version 0.1.0")
        git(extra, "push", "-q", "origin", "main")
        code, out = run(["release", "0.1.0"], extra)
        check("the fixture package releases with a locked dependency", code == 0 and "tagged v0.1.0" in out, out)

        snapshot = pathlib.Path(arguments.snapshot).resolve() if arguments.snapshot else work / "snapshot"
        done = subprocess.run(["node", str(ROOT / "website" / "scripts" / "generate-packages.mjs"), "--api", api, "--out", str(snapshot), "--pudu", pudu], env=environment, capture_output=True, text=True, timeout=300)
        written = json.loads((snapshot / "packages.json").read_text()) if (snapshot / "packages.json").exists() else {}
        projects = written.get("projects", [])
        check("the website's package data comes from the GitHub API", done.returncode == 0 and [p["name"] for p in projects] == ["@alice/json-kit", "@alice/json-kit-extra"], done.stdout + done.stderr)
        latest = projects[0]["latest"] if projects else ""
        check("it carries the releases GitHub lists, newest last", latest == "1.1.0" and [r["version"] for r in projects[0]["releases"]] == ["1.0.0", "1.0.1", "1.1.0"], json.dumps(projects)[:400])
        docs = snapshot / "docs" / "@alice" / "json-kit.json"
        discussion_path = snapshot / "discussions" / "@alice" / "json-kit.json"
        discussion_data = json.loads(discussion_path.read_text()) if discussion_path.exists() else {}
        check("it carries the latest release's files and API catalogue", (snapshot / "files" / "@alice" / "json-kit" / latest / "src" / "JsonKit" / "Parse.pudu").exists() and docs.exists() and "one" in docs.read_text(), done.stderr)
        extra_docs = snapshot / "docs" / "@alice" / "json-kit-extra.json"
        check("it installs a package's locked dependencies before building its catalogue", done.returncode == 0 and extra_docs.exists() and "wrapped" in extra_docs.read_text(), done.stdout + done.stderr)
        check("the published snapshot keeps the release's own files, not deps/", not (snapshot / "files" / "@alice" / "json-kit-extra" / "0.1.0" / "deps").exists()),
        check("it separates public tickets from contributions and uses canonical pull URLs", len(discussion_data.get("tickets", [])) == 1 and discussion_data["tickets"][0]["number"] == 42 and discussion_data["tickets"][0]["labels"] == ["bug"] and len(discussion_data.get("contributions", [])) == 1 and discussion_data["contributions"][0]["state"] == "merged" and discussion_data["contributions"][0]["url"].endswith("/pull/56") and "tickets" not in projects[0], json.dumps(discussion_data)[:500])
        check("it keeps declaration search facts in the dynamic snapshot", any(entry["name"] == "one" and entry["moduleName"] == "JsonKit.Parse" for entry in projects[0]["searchEntries"]), json.dumps(projects[0]["searchEntries"])[:500])
        GitHub.seen.clear()
        again = subprocess.run(["node", str(ROOT / "website" / "scripts" / "generate-packages.mjs"), "--api", api, "--out", str(snapshot), "--pudu", pudu], env=environment, capture_output=True, text=True, timeout=300)
        rewritten = json.loads((snapshot / "packages.json").read_text()) if (snapshot / "packages.json").exists() else {}
        fetched = [path for kind, path in GitHub.seen if kind == "GET"]
        answered = [path for kind, path in GitHub.seen if kind == "304"]
        check("an unchanged package is reused on the next build without its archive", again.returncode == 0 and not any("/tarball/" in path for path in fetched) and not any("/contents/" in path for path in fetched) and "2 reused" in again.stdout, again.stdout + again.stderr)
        check("the next build asks conditionally and GitHub answers not modified", len(answered) >= 4 and "not modified" in again.stdout, again.stdout)
        check("a reused package keeps its releases, files, and API catalogue", rewritten.get("projects", [{}])[0].get("releases") == projects[0]["releases"] and (snapshot / "files" / "@alice" / "json-kit" / latest / "src" / "JsonKit" / "Parse.pudu").exists() and docs.exists(), again.stderr)
        poisoned = json.loads((snapshot / "packages.json").read_text())
        poisoned["projects"][0]["searchEntries"] = []
        (snapshot / "packages.json").write_text(json.dumps(poisoned))
        shutil.rmtree(snapshot / "docs", ignore_errors=True)
        GitHub.seen.clear()
        healed = subprocess.run(["node", str(ROOT / "website" / "scripts" / "generate-packages.mjs"), "--api", api, "--out", str(snapshot), "--pudu", pudu], env=environment, capture_output=True, text=True, timeout=300)
        restored = json.loads((snapshot / "packages.json").read_text()).get("projects", [{}])[0]
        check("a reused package without search facts rebuilds its catalogue from the carried files", healed.returncode == 0 and "2 reused" in healed.stdout and any(entry["name"] == "one" and entry["moduleName"] == "JsonKit.Parse" for entry in restored.get("searchEntries", [])) and docs.exists() and not any("/tarball/" in path for kind, path in GitHub.seen), healed.stdout + healed.stderr + json.dumps(restored.get("searchEntries", []))[:500])
        library(lib, "1.2.0")
        code, out = run(["release", "1.2.0"], lib)
        check("a release inside its package root names no module outside it", code == 0 and "outside the package root" not in out, out)
        GitHub.seen.clear()
        starved = subprocess.run(["node", str(ROOT / "website" / "scripts" / "generate-packages.mjs"), "--api", api, "--out", str(snapshot), "--pudu", pudu], env=dict(environment, PUDU_GITHUB_RESERVE="100000"), capture_output=True, text=True, timeout=300)
        kept = json.loads((snapshot / "packages.json").read_text()).get("projects", [{}])[0]
        check("a low rate-limit budget keeps the previous entry instead of failing", code == 0 and starved.returncode == 0 and kept.get("latest") == "1.1.0" and "1 deferred" in starved.stdout and not any("/tarball/" in path for kind, path in GitHub.seen), starved.stdout + starved.stderr + out)
        GitHub.seen.clear()
        fresh_build = subprocess.run(["node", str(ROOT / "website" / "scripts" / "generate-packages.mjs"), "--api", api, "--out", str(snapshot), "--pudu", pudu], env=environment, capture_output=True, text=True, timeout=300)
        renewed = json.loads((snapshot / "packages.json").read_text()).get("projects", [{}])[0]
        new_contents = [path for kind, path in GitHub.seen if kind == "GET" and "/contents/" in path]
        check("a new tag refreshes the package and reads only the new tag's manifest", fresh_build.returncode == 0 and renewed.get("latest") == "1.2.0" and "1 refreshed" in fresh_build.stdout and any("/tarball/" in path for kind, path in GitHub.seen) and len(new_contents) == 1 and (snapshot / "files" / "@alice" / "json-kit" / "1.2.0" / "pudu.toml").exists(), fresh_build.stdout + fresh_build.stderr + str(new_contents))
        handles = written.get("handles", [])
        avatar_file = snapshot / "avatars" / "alice.png"
        check("it copies the GitHub profile avatar into the package snapshot", len(handles) == 1 and handles[0]["avatar"] == "/packages/avatars/alice.png" and handles[0]["avatarUrl"].endswith("/avatar.png") and avatar_file.exists() and avatar_file.read_bytes() == AVATAR_PNG)

        write(lib / "src" / "App" / "Context.pudu", "module App.Context\n\n/// A label.\nexport fn label() -> Str {\n  \"app\"\n}\n")
        write(lib / "src" / "Main.pudu", "module Main\n\nimport JsonKit.Parse as Parse\n\nfn main() -> Int {\n  Parse.one() - 1\n}\n")
        library(lib, "1.3.0")
        code, out = run(["release", "1.3.0"], lib)
        warning = next((line for line in out.splitlines() if "outside the package root" in line), "")
        check("a release names each module outside the package root and still publishes", code == 0 and "outside the package root JsonKit" in warning and "src/App/Context.pudu" in warning and "tagged v1.3.0" in out, out)
        check("the executable entry beside the root is not named", "Main.pudu" not in warning, warning)

        def sourced(source, version):
            manifest = f'[package]\nname = "@alice/json-kit"\nversion = "{version}"\nsource = "{source}"\n'
            write(lib / "pudu.toml", manifest)
            git(lib, "add", "-A")
            git(lib, "commit", "-qm", f"source {source}")

        wrong = lib / "src" / "JsonKit" / "Wrong.pudu"
        write(wrong, "module JsonKit.Wrong\n\nexport fn wrong() -> Int {\n  \"text\"\n}\n")
        for source in ["src/", "./src", "."]:
            sourced(source, "1.4.0")
            code, out = run(["release", "1.4.0"], lib)
            check(f"a module that does not check stops a release whose source is {source}", code != 0 and "E3001" in out and "tagged" not in out, out)
        wrong.unlink()
        write(lib / "empty" / "README.md", "No modules here.\n")
        sourced("empty", "1.4.0")
        code, out = run(["release", "1.4.0"], lib)
        check("a release without modules is refused", code != 0 and "no modules" in out and "tagged" not in out, out)
        nested = lib / "packages" / "extra"
        library(nested, "1.4.0")
        code, out = run(["release", "1.4.0"], nested)
        check("a release from a directory inside its repository is refused", code != 0 and "packages/extra" in out and "[workspace]" in out and "tagged" not in out, out)
        sourced("src/", "1.4.0")
        code, out = run(["release", "1.4.0"], lib)
        check("a source directory written with a slash is released", code == 0 and "tagged v1.4.0" in out, out)

        package_workspace.checks(check, run, git, repository, write, work, GitHub)
        test_memory.checks(check, run, write, work)

        code, out = run(["logout"], lib)
        check("logout forgets the token", code == 0 and "signed out" in out, out)
        code, out = run(["whoami"], lib)
        check("after logout there is no account", code != 0 and "not signed in" in out, out)
    finally:
        server.shutdown()
        if not arguments.keep:
            shutil.rmtree(work, ignore_errors=True)
    if FAILURES:
        print(f"\n{len(FAILURES)} failed")
        sys.exit(1)
    print("\nall package checks passed")


if __name__ == "__main__":
    main()
