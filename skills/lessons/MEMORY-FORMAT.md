# Memory format

Memory is knowledge about the project that is not a decision: how a part of it really behaves, learned the hard way. One file per area, kebab-case (`build.md`, `checkout-api.md`), plus a `README.md` index in the same folder.

## Area file

~~~md
# Build

How the project builds and type-checks: `package.json` scripts, `tsconfig*.json` and the CI workflow `.github/workflows/ci.yml`.

## Type-check runs per package

Read when: a type error appears in CI but not locally, or when editing a `tsconfig*.json`.

`pnpm typecheck` runs `tsc -b` from the root, which skips `packages/legacy`; CI also runs `pnpm -F legacy typecheck`. Run both before pushing a change under `packages/legacy/`.
~~~

- Line 1: `# ` and the area's name; then one or two lines on what the file covers and which files the area spans.
- One `##` section per fact or tight group of facts, each opening with a `Read when:` line listing the situations it serves: files being changed, an error seen, a task.
- Write what is true now, with names someone can check: file paths, commands, numbers. No history, no "we used to".

## Index

`README.md` holds one line per area file, in name order. Create it with the first area file.

~~~md
# Memory

- [build.md](build.md): builds and type-checks; read when CI and local results differ, or when editing build config.
- [checkout-api.md](checkout-api.md): the checkout service's quirks; read when calling or changing `src/checkout/`.
~~~

## Rules

- Add a fact to the area file it belongs to; a new area gets a new file and an index line.
- A note that proves wrong is fixed in place; an obsolete one is deleted, and its index line with it when the file goes.
- Keep out what has a better home: a decision from a trade-off belongs in the repo's decision docs (an ADR, or AGENTS.md beside the rule); a rule lint already enforces needs no note; a fact one file or command shows stays in that file; feature history is ship-it's records; a slowdown with a fix is friction.
- Keep an area file under 150 lines; past that, split it into narrower areas.
