# Repository instructions for awtwall

These instructions apply to the entire repository.

## Merge and release authorization

Apply the user's authorization to the requested operation and work, without introducing unnecessary repeat approvals.

- **Implementation is not publication.** A request to investigate, fix, revise, implement, or test permits that scoped work and appropriate feature branches/pull requests; it does not by itself authorize merging to the default branch, creating a tag, or publishing a release.
- **Act on explicit delivery instructions.** "Merge", "push/apply directly to main", and "publish/release" authorize their respective operations for the specified change. "Merge and release" authorizes both; an explicit request to make a release also authorizes the necessary merge of that release's scoped changes unless the user sets a different destination or restriction. Do not add separate approval gates for already-authorized steps.
- **Authorization survives revisions.** An approved merge/release remains authorized while the same work is being prepared or corrected. If the user interrupts that release to request a small bug fix, "working", "looks good", "good to go", "continue", or equivalent confirmation can resume the *existing, pending* authorization when that intent is clear. Do not demand a repeated release request.
- **Honor pauses and cancellations.** "Wait", "hold off", or similar pauses publication until the user signals resumption; cancellation or an explicit "do not release" withdraws that permission. If the requested release's scope, target, or version changes materially, seek fresh authorization before publication.
- **Authorization is single-use, not a standing mandate.** Once the authorized merge or release is completed, its approval is consumed. A follow-up correction after publication requires new approval to merge or publish, even if it relates to the same feature. Generic praise such as "perfect" or "that works" does not authorize a *new* merge or release.
- **Testing is not a mandatory user checkpoint.** The user may authorize a merge/release without manual runtime testing. Perform available automated checks when practical, distinguish CI/static checks from actual runtime testing, and disclose any important unverified behavior. Do not block solely for missing user testing when the user explicitly chooses to proceed; disclose substantive test failures rather than silently treating them as success.
- **Publishing workflows are publication actions.** Do not create or trigger a one-use release bridge, automatic publisher, tag, GitHub Release, or other distribution publication without an active authorization for that particular publication. Drafting notes, choosing a candidate version, and preparing a normal feature PR do not by themselves require release approval.
- **When no delivery approval exists, stop before delivery.** Leave implementation on the requested branch or a normal review branch/PR and report what is awaiting authorization. Preserve existing repository-specific validation, tagging, security, and release-note requirements when proceeding with an authorized operation.

## Project shape

- `awtwall` is the main application. Keep it as a single Bash executable unless the maintainer explicitly asks to split it.
- `awtwall-installer` manages manual installation and manual uninstall behavior.
- `awtwall-update` updates manual installations from the repository.
- `README.md`, `INSTALL.md`, `UPDATE.md`, `UNINSTALL.md`, and `USAGE.md` are the canonical user-facing documentation.
- `tests/` contains focused regression tests. Add or extend tests when behavior changes can be exercised non-interactively.

## Behavior to preserve

- Supported wallpaper backends are `awww` / `swww`, `hyprpaper`, and `mpvpaper`.
- Supported preview paths include `kitty`, `img2sixel`, `chafa`, ImageMagick with SIXEL support, and preview-disabled mode.
- User state lives under `~/.config/awtwall/`; disposable cache/debug data lives under `~/.cache/awtwall/`.
- Preserve per-output wallpaper state and restore behavior.
- Preserve keyboard-first controls and mouse support.
- Setting menus must continue to support direct number selection and closing by pressing the same setting key again.
- `--select-only` is an isolation boundary: it must not apply a wallpaper, require a wallpaper backend, run post-apply hooks, expose normal backend/display targeting controls, or mutate normal wallpaper/backend persistence state.
- Do not change compositor monitor configuration. Display discovery is read-only.

## Change discipline

- Inspect the current implementation and relevant tests before editing.
- Make the smallest complete change that fixes the requested behavior.
- Preserve unrelated behavior and user-visible defaults unless the task explicitly changes them.
- Do not invent package names, compositor APIs, paths, config keys, release versions, tags, or AUR state.
- Keep installation modes distinct. AUR installations are package-manager-managed; manual installs use `awtwall-installer` / `awtwall-update` and normally live under `~/.local/bin`.
- Do not make `awtwall-update` overwrite an AUR-managed `/usr/bin/awtwall`.
- Treat release/tag/AUR publication as separate state. Do not create, move, replace, or delete a release/tag, or publish/update the AUR package, unless explicitly requested. GitHub Release approval does not automatically authorize publishing or updating the AUR package, or vice versa, unless both are explicitly included.

## Validation

For Bash or behavior changes, run `bash tests/validate.sh` from a clone. This is the shared validation entrypoint for local contributors and active CI. Keep test code and this entrypoint portable and public; keep private workflow configuration out of public exports.

Run `shellcheck` on changed shell files when it is available and the repository's existing style does not intentionally conflict with it.

For documentation-only changes, verify Markdown links/paths against the current tree and run `git diff --check` when working from a local checkout.

Do not claim runtime wallpaper, compositor, preview, or terminal UI behavior is verified unless it was actually exercised in an appropriate Wayland session.

## Documentation and releases

- Match validation to the change: prose-only edits get diff/link checks, code/config changes targeted tests, and mixed, uncertain, shared-infrastructure changes or releases full required validation. Preserve required checks.
- Keep human-facing docs, help, menus, notifications, and release notes short; retain necessary safeguards and detail in reference files.

- Keep `README.md` concise and link dedicated guides by their exact filenames, followed by a short description.
- When installation behavior changes, update `INSTALL.md` and any affected installer text together.
- When update behavior changes, update `UPDATE.md` and `awtwall-update` together.
- When uninstall behavior changes, update `UNINSTALL.md` and `awtwall-installer` together.
- Release notes should link to the canonical install, update, and uninstall guides rather than duplicating long command sections.
- Release notes must describe only behavior actually present in the tagged release. Do not move a tag just to pick up later documentation changes unless explicitly instructed.

### Private validation and manual release maintenance

Forgejo is the sole Actions platform. Do not restore GitHub or Gitea workflows, automated issue bots, or temporary GitHub Actions publication bridges. Keep obsolete CI in Git history. Public GitHub release changes require an explicitly authorized direct API or authenticated CLI operation.

- Before writing, verify the exact release name, target, draft/prerelease state, and tag SHA.
- Derive the intended notes from the current published body; preserve unrelated sections.
- Update only the existing release body. Never recreate, delete, or move its tag to change notes.
- Immediately reread the release and verify the intended body and unchanged metadata.
- If direct authenticated release maintenance is unavailable, stop before publication and report the blocker.
