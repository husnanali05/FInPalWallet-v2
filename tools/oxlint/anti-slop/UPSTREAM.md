# Anti-Slop Upstream Provenance

- **Source repository:** `https://github.com/dmmulroy/anti-slop`
- **Source commit:** `63dbb09f73438e550a6991dc6d778f979ffbf183`
- **Installed path:** `tools/oxlint/anti-slop/` (generic plugin entry: `./tools/oxlint/anti-slop/index.ts`)
- **Oxlint & `@oxlint/plugins` version:** `1.97.0`
- **Intentional deviations:**
  - `anti-slop-effect` (`./tools/oxlint/anti-slop/effect/index.ts`) is not registered in `.oxlintrc.json` and the `effect/` directory was removed because `effect` is not a dependency of this repository.
  - Added `build/**`, `dist/**`, `node_modules/**`, and `.dart_tool/**` to `ignorePatterns` for Flutter + TypeScript monorepo hygiene.
