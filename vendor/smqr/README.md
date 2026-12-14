# vendor/smqr

A copy of `@smqr/core`, the SMQR verifier, so this app builds without the other repositories. The canonical source is `packages/smqr` in smqr-api.

- Do not edit these files here. Change them in smqr-api, then run `npm run sync-smqr` (or `make sync-smqr`) and commit the result.
- `npm install` compiles it into `dist/` (git-ignored) through the `postinstall` script. Run `npm run build:smqr` to compile it again by hand.
- The app imports it as `@smqr/core` (`"file:./vendor/smqr"` in `package.json`).
