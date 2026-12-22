---
name: Playground Release
description: Release a new Playground version end to end - sync the advertised Chemical compiler version everywhere, verify it builds and tests locally, publish the playground GitHub release that builds the pg-* assets, deploy through the Deploy Playground workflow, and verify the live site.
---

# Playground Release

Repositories involved:

- `chemicallang/playground` - this repo (the site + playground server).
- `chemicallang/chemical` - the compiler it runs and advertises.
- `chemicallang/chemical` on Docker Hub - the runtime images.

The production binary serves **chemicallang.com** (the homepage comes from
`src/pages/index.ch`) and **/playground**. So "update the website" and "update the
playground" are the same change.

Read the whole skill first. Some steps are hard to undo (a pushed tag, a published
release, a deployed binary, Docker Hub pulls).

## What a release is here

1. A tag/release `vX.Y.Z` on `chemicallang/playground` (tags are `v1.x.y`; the
   latest at the time of writing is `v1.5.12`).
2. `.github/workflows/release.yml` triggers on `release: [created]` and builds a
   matrix `{ubuntu-latest, windows-latest} x {llvm, tcc}`, uploading assets named:
   - `pg-linux-x64`, `pg-linux-x64-tcc`
   - `pg-win-x64.exe`, `pg-win-x64-tcc.exe`
3. `.github/workflows/deploy.yml` (`workflow_dispatch`) checks out the repo and
   runs `./deploy.sh --use-release [--version TAG] [--no-tcc]`. `deploy.sh`
   downloads `pg-linux-x64-tcc` (default) or `pg-linux-x64` from the release,
   uploads it plus the PNG assets to the server, swaps the binary and restarts
   the service (with rollback on failure).
4. Users compile code in Docker using `chemicallang/chemical:<version>-ubuntu`,
   selected from the version dropdown.

## Inputs to agree on first

- `PLAYGROUND_VERSION` - the new playground tag, e.g. `v1.5.13`.
- `CHEMICAL_VERSION` - the Chemical release to advertise and run, e.g. `v0.6.7`.
- Whether to deploy immediately after publishing.

Preconditions:

```bash
cd sites/playground
git status --short                 # know what is dirty before you start
git fetch origin --tags
git log -1 --oneline
docker --version                  # required for the playground's runtime tests
```

## Step 0 - pick the Chemical version

```bash
# local source of truth (the checkout may be ahead of the published release)
cd ../../chemical && git tag --sort=-v:refname | head -5
# published releases (API; note every Chemical release is marked prerelease)
curl -sS "https://api.github.com/repos/chemicallang/chemical/releases?per_page=5" \
  | grep -E '"tag_name"|"prerelease"'
```

Confirm the release assets and Docker images exist **before** advertising it:

```bash
for a in linux-x64.zip linux-x64-tcc.zip windows-x64.zip macos-arm64.zip; do
  curl -sIL -o /dev/null -w "$a %{http_code}\n" \
    "https://github.com/chemicallang/chemical/releases/download/v0.6.7/$a"
done
# Docker Hub tags must include v0.6.7-ubuntu and v0.6.7-tcc-ubuntu
curl -sS "https://hub.docker.com/v2/repositories/chemicallang/chemical/tags?page_size=50" \
  | grep -o '"name":"v0.6.7[^"]*"'
```

**Gotcha:** all Chemical releases are marked *pre-release*, so
`github.com/chemicallang/chemical/releases/latest` **404s**. Never use
`/releases/latest` in links; always use the explicit tag.

## Step 1 - update every place that pins the Chemical version

Version encoding: `0.6.7` -> `67` (minor and patch concatenated: `0.5.11` ->
`511`). Docker tag: `v0.6.7-ubuntu`.

- `src/versions.ch` - the single source of truth:
  - the `V_<n>` constants (keep exactly the **latest 3**),
  - `V_DEFAULT` (newest),
  - `SUPPORTED_VERSIONS` and `SUPPORTED_COUNT`,
  - `version_from_hash` (it hashes each supported version with `version_hash`,
    which wraps `fnv1_hash_view` - keep it identical to what `app/main.ch` computes),
  - `docker_tag_suffix`, `version_label`.
- `tests/src/versions_test.ch` - every expected constant, tag and label.
- `tests/src/docker_test.ch` - default version assertions.
- `src/pages/index.ch` - the "Latest release" link **and all 18 download URLs**
  (Windows/Linux/macOS x LLVM/TinyCC/LSP x x64/arm64). Asset names:
  `windows-x64.zip`, `windows-x64-tcc.zip`, `windows-x64-lsp.zip`,
  `windows-arm64*.zip`, `linux-x64*`, `linux-arm64*`, `macos-x64*`, `macos-arm64*`.
- `scripts/setup-server.sh` - the smoke-test payload `"version": "511"` and the
  fallback `IMAGE_TAGS`.
- `scripts/setup-server-remote.sh` - the default `IMAGE_TAGS`.
- `src/docker.ch` - `CompileSettings.version` defaults to `V_511`; it should use
  `V_DEFAULT` rather than a literal if it does not already.

Find leftovers:

```bash
grep -rnE 'v0\.[0-9]+\.[0-9]+|V_[0-9]+|[^0-9](511|510|59)[^0-9]' \
  src app tests scripts README.md
```

`scripts/setup-server.sh` derives image tags from `src/versions.ch` with
`grep -oE 'v[0-9]+\.[0-9]+\.[0-9]+-ubuntu'`, so keeping that file accurate keeps
server setup accurate too.

## Step 2 - build locally

The helper scripts under `scripts/` still assume the old monorepo layout
(`<chemical>/lang/compiled/playground`) and compute the wrong root in the
standalone workspace checkout. Until they are fixed, build directly from the
playground root with the in-tree compiler:

```bash
cd sites/playground
COMPILER=../../chemical/cmake-build-debug/TCCCompiler   # or .../Compiler for LLVM
"$COMPILER" chemical.mod --no-cache -o build/playground.exe
"$COMPILER" chemical.mod --test --no-cache -o build/tests.exe
./build/tests.exe
```

Notes:

- The first full build is slow (well over 10 minutes). Run it in the background.
- The code must compile against the **current** Chemical, because
  `release.yml` installs `chemicallang/install@v1.1` with `version: latest`.
  Consider pinning that to `CHEMICAL_VERSION` for reproducible releases.
- Recent Chemical versions enforce safety rules the old code predates: extern
  calls, raw-pointer indexing/field access need `unsafe { }`, `fs` moved out of
  `std`, `std::string_view(*char, len)` and the promise/future internals changed.
  Expect to port call sites, not just rename things.

## Step 3 - run the tests

```bash
cd sites/playground
./build/tests.exe                                   # unit/integration suite
PLAYGROUND_TEST_PORT=8123 ./scripts/playground-build-test.sh   # route probe (after fixing its root path)
```

- The Docker-backed tests and the `/submit` round-trip need the user running the
  binary to be in the `docker` group (`docker info` must work without sudo).
- The compile round-trip uses the image for the advertised version, so pull it
  locally first: `docker pull chemicallang/chemical:v0.6.7-ubuntu`.

## Step 4 - commit, tag, publish

```bash
cd sites/playground
git add -A
git commit -m "release: vX.Y.Z (Chemical vA.B.C)"
git push origin main

git tag vX.Y.Z
git push origin vX.Y.Z
```

Then create the GitHub release for that tag (the workflow fires on release
creation, not on the tag push):

```bash
gh release create vX.Y.Z --repo chemicallang/playground --target main \
  --title vX.Y.Z --notes-file /tmp/opencode/vX.Y.Z-notes.md
```

Include the bundled/supported Chemical version in the notes. If `gh` is not
authenticated (it currently cannot reach `api.github.com` in this environment),
use the GitHub web UI instead.

Verify the workflow and its assets:

```bash
gh run list --repo chemicallang/playground --workflow "Build and Release Playground" --limit 3
gh release view vX.Y.Z --repo chemicallang/playground --json assets --jq '.assets[].name'
```

## Step 5 - deploy

Preferred: GitHub Actions -> **Deploy Playground** -> Run workflow (optional
`version=vX.Y.Z`, `no_tcc`). It needs the repo secrets `DEPLOY_SSH_KEY`,
`DEPLOY_KNOWN_HOSTS`, `DEPLOY_USER`, `DEPLOY_HOST`, `DEPLOY_PORT`, `DEPLOY_PATH`.

Locally (`deploy.env`, the SSH key and the pinned `known_hosts` are gitignored):

```bash
cd sites/playground
./deploy.sh --use-release --version vX.Y.Z          # TCC playground asset
# ./deploy.sh --use-release --version vX.Y.Z --no-tcc
```

**Before or right after deploying**, make sure the production host has the new
runtime images (a normal deploy does not pull them):

```bash
ssh playground 'docker pull chemicallang/chemical:vA.B.C-ubuntu'
# and vA.B.C-tcc-ubuntu if the tcc image is used
```

Alternatively re-run `./scripts/setup-server.sh`, which pulls every tag it finds
in `src/versions.ch`.

## Step 6 - verify

```bash
curl -fsS https://chemicallang.com/ | grep -o 'vA\.B\.C' | head
curl -fsS -o /dev/null -w '%{http_code}\n' https://chemicallang.com/playground
ssh playground 'journalctl -u playground.service -n 50 --no-pager'
```

Then run a real compile round-trip against the deployed service (this is the
only check that proves the advertised compiler + Docker image actually work):

```bash
# POST the same JSON the setup script sends to the server's /submit, with
# settings.version set to the advertised version and a hello-world program.
ssh playground 'curl -s -X POST --data-binary @- http://127.0.0.1:8080/submit' < submit.json
```

Expect `{ "type" : "output", "status" : 0, ... }`. A `status` of `-1` means the
Docker timeout was hit; a non-zero status with empty output means the compiler
or the produced binary failed inside the container.

Known issue (as of Chemical 0.6.7/0.6.8): `--use-tcc` output segfaults on any
program that touches stdio, while LLVM output works. The playground therefore
defaults to LLVM (`use-tcc` unchecked). Re-check this before advertising a new
version, and do not assume the `-tcc-ubuntu` image is different - it crashes
too.

## Gotchas

- Chemical releases are prereleases: `/releases/latest` does not resolve; all
  links must use the explicit tag.
- Do not advertise a Chemical version before both its GitHub assets and its
  Docker Hub `<version>-ubuntu` image exist.
- Keep exactly three supported versions in `versions.ch`.
- `deploy.sh` only accepts a Linux ELF binary and enforces
  `DEPLOY_PATH=/home/playground/app`.
- `deploy.env` is a secret. Never print or commit it.
- The release workflow compiles with `install@v1.1` `version: latest`; if that
  resolves differently from `CHEMICAL_VERSION`, the release may not build.
- The playground runs untrusted code: the Docker socket is root-equivalent.
  Keep the host dedicated and the deploy key protected.

## Final checklist

- [ ] `CHEMICAL_VERSION` has GitHub assets and `<version>-ubuntu` Docker images
- [ ] `src/versions.ch`, tests, `src/pages/index.ch`, setup scripts all updated
- [ ] No stale `v0.x.y` / `V_xxx` literals (`grep`)
- [ ] `build/playground.exe` and `build/tests.exe` compile with current Chemical
- [ ] `tests.exe` passes; route probe passes; `/submit` round-trip works
- [ ] Version bump committed and pushed to `main`
- [ ] GitHub release `vX.Y.Z` created; release workflow succeeded; `pg-*` assets present
- [ ] Deployed via Deploy Playground workflow or `deploy.sh --use-release`
- [ ] Production host has the new Docker images pulled
- [ ] chemicallang.com shows the new Chemical version and `/playground` responds
