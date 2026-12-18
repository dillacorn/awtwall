# Repository instructions for awtwall

These instructions apply to the entire repository.

## Merge and release authorization

Apply the user's authorization to the exact requested operation, version and destination. Complete scoped changes and validation on a development branch, then obtain explicit version-specific final approval before delivery. An explicit instruction approving a named candidate for release once its required checks pass satisfies that checkpoint; generic praise or open-ended permission does not. Do not ask again for the same approved candidate.

- **Implementation is not publication.** A request to investigate, fix, revise, implement, or test permits that scoped work and appropriate feature branches/pull requests; it does not by itself authorize merging to the default branch, creating a tag, or publishing a release.
- **Act on explicit delivery instructions.** "Merge", "push/apply directly to main", and "publish/release" authorize their respective operations for the specified change. Explicit version-specific release approval also authorizes the necessary merge unless restricted. Forgejo, GitHub and AUR delivery are distinct targets.
- **Candidate changes require renewed approval.** Do not reuse approval for a different version, destination, materially changed scope or new deferred release blocker. Small corrections and required validation within the same explicitly approved scope do not require repeated approval.
- **Honor pauses and cancellations.** "Wait", "hold off", or similar pauses publication until the user signals resumption; cancellation or an explicit "do not release" withdraws that permission. If the requested release's scope, target, or version changes materially, seek fresh authorization before publication.
- **Authorization is single-use, not a standing mandate.** Once the authorized merge or release is completed, its approval is consumed. A follow-up correction after publication requires new approval to merge or publish, even if it relates to the same feature. Generic praise such as "perfect" or "that works" does not authorize a *new* merge or release.
- **Testing is not a mandatory user checkpoint.** The user may authorize a merge/release without manual runtime testing. Perform available automated checks when practical, distinguish CI/static checks from actual runtime testing, and disclose any important unverified behavior. Do not block solely for missing user testing when the user explicitly chooses to proceed; disclose substantive test failures rather than silently treating them as success.
- **Publishing workflows are publication actions.** Do not create or trigger a one-use release bridge, automatic publisher, tag, GitHub Release, or other distribution publication without an active authorization for that particular publication. Drafting notes, choosing a candidate version, and preparing a normal feature PR do not by themselves require release approval.
- **When no delivery approval exists, stop before delivery.** Leave implementation on the requested branch or a normal review branch/PR and report what is awaiting authorization. Preserve existing repository-specific validation, tagging, security, and release-note requirements when proceeding with an authorized operation.

## Repository roles and delivery order

- Forgejo `dillacorn/awtwall` is the primary development repository: development branches, complete private CI validation, prereleases, and stable releases are published here first.
- GitHub `dillacorn/awtwall` is the public distribution repository; `awtwall-update` installs from its `main`. Sync GitHub only after the corresponding Forgejo stable release exists, and only with the maintainer's separate review and approval for that GitHub publication.
- The AUR `awtwall` package is the downstream Arch Linux distribution channel. Update it only after the GitHub release and source archive are verified, and only with explicit approval. Per Change discipline above, approvals do not carry between GitHub and AUR.
- Keep private repository details out of content exported to GitHub. Do not automatically publish AGENTS.md guidance to GitHub; the public copy stays at the last explicitly approved version.
- The cross-repository publication standard (approval model, evidence reuse, snapshot and release tracks, AUR rules) is `PUBLISHING.md` in the private `dillacorn/github-publisher` repository. This file's stricter repository-specific gates remain binding.

### AUR package updates

The AUR SSH authentication lives on the maintainer's Arch Linux desktop. When that machine is available to the agent and explicitly authorized, the agent may publish directly from it; the 3.1.1 publication was completed that way. Otherwise, provide complete, safe, copy-ready commands for the maintainer to run interactively on that machine: outer syntax usable from both Bash and Fish, no secrets echoed, and no step that depends on unverified state. Verify AUR publication with `git ls-remote` against the AUR remote; the AUR RPC cache may lag a git push, so RPC-only checks are not sufficient immediately after submission.

Before presenting those commands, verify from the repository side:

- The exact Forgejo release/tag and its matching GitHub release/tag. The AUR update targets exactly that version and tag; do not bump, rewrite, or reuse version or tag numbers.
- The GitHub source archive URL is pinned to the exact tag rather than a moving branch, and its checksum matches what the PKGBUILD must expect.
- PKGBUILD changes stay consistent with `.SRCINFO`: require refreshing checksums, regenerating `.SRCINFO`, a successful local package build, and review of packaged contents before submitting to the AUR.
- The remote AUR state matches expectations (maintainer confirms the current AUR repository), and submission uses the maintainer's desktop SSH key through their established AUR workflow.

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
- Resolve automatic icon style once for interactive browsing using optional Fontconfig; fall back to Unicode when no Nerd Font is detected or the probe fails. Explicit CLI style overrides environment style. Never install fonts or probe during restore/random-only operations.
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

For Bash or behavior changes, run the directly affected regressions during development; run `bash tests/validate.sh` from a clone for final stable validation or when risk requires broader coverage. This is the shared validation entrypoint for local contributors and active CI. Keep test code and this entrypoint portable and public; keep private workflow configuration out of public exports.

Run `shellcheck` on changed shell files when it is available and the repository's existing style does not intentionally conflict with it.

For documentation-only changes (including AGENTS.md), verify the exact diff and relevant Markdown links/paths; run `git diff --check` when working from a local checkout. Do not trigger full application CI for prose-only instructions, release metadata or published release-body edits. Reuse the verified full baseline when runtime, packaging, test coverage, runner isolation and security boundaries are unchanged. Focused checks are appropriate for private testing iterations. Mixed, uncertain, security or packaging changes require broader early checks when concrete risk warrants them; new stable releases always require full shared validation. Never bypass required checks or rerun identical successful CI merely because a ref changes.

Do not claim runtime wallpaper, compositor, preview, or terminal UI behavior is verified unless it was actually exercised in an appropriate Wayland session.

## Documentation and releases

- Before publishing a new stable release, compare the candidate against the previous public stable tag, verify the version in `awtwall`, tag availability, relevant tests, packaging/install/update contracts and release target. Review live issues and pull requests for release blockers; do not silently defer unresolved blockers or close them just to ship. No unrelated open work may be merged. Require successful full Forgejo validation of the exact candidate. Prefer fast-forward-only delivery to main; identical validated candidate and main SHAs do not require duplicate CI. Verify main, tag and release metadata after each write.
- Keep human-facing docs, help, menus, notifications, and release notes short; retain necessary safeguards and detail in reference files.

- Keep `README.md` concise and link dedicated guides by their exact filenames, followed by a short description.
- When installation behavior changes, update `INSTALL.md` and any affected installer text together.
- When update behavior changes, update `UPDATE.md` and `awtwall-update` together.
- When uninstall behavior changes, update `UNINSTALL.md` and `awtwall-installer` together.
- Release notes should link to the canonical install, update, and uninstall guides rather than duplicating long command sections.
- Published Forgejo and GitHub release bodies are the authoritative release notes for their respective releases. Do not commit per-version release drafts or maintain a separate release-notes directory.
- Compare against the previous public stable release and summarize only net user-visible changes that ship. Describe a new feature once; omit bugs introduced and resolved during the same cycle, intermediate designs, reverted work, failed CI and development chronology.
- Write release notes in the maintainer's natural voice: a short overview and concise, meaningful user-facing bullets. Stable release notes are a changelog, not a validation report. Omit Validation sections, test counts, internal CI status, private infrastructure, maintainer testing anecdotes and maintainer-only migrations. Retain consequential limitations and user-required migration instructions. Record CI, readiness and runtime coverage separately in private review records. No arbitrary word-count ceiling.
- Do not move a tag just to pick up later documentation changes unless explicitly instructed.

### Private validation and manual release maintenance

Forgejo is the sole Actions platform. Do not restore GitHub or Gitea workflows, automated issue bots, or temporary GitHub Actions publication bridges. Keep obsolete CI in Git history. Public GitHub release changes require an explicitly authorized direct API or authenticated CLI operation.

- Before writing, verify the exact release name, target, draft/prerelease state, and tag SHA.
- Derive the intended notes from the current published body; preserve unrelated sections.
- Update only the existing release body. Never recreate, delete, or move its tag to change notes.
- Immediately reread the release and verify the intended body and unchanged metadata.
- If direct authenticated release maintenance is unavailable, stop before publication and report the blocker.

## Private testing versus stable delivery

- During iterative development, run the narrowest relevant executable regressions, syntax checks, and affected artifact or checksum checks first. Avoid repeatedly dispatching full CI for each refinement or prose-only `AGENTS.md` change. Verify the exact diff and applicable documentation links.
- With explicit authorization, a testing-only fast-forward to private Forgejo main or a distinct, clearly marked immutable private prerelease may precede full release CI. Use a new candidate identifier for subsequent iterations; preserve existing tags and stable update selection. Use the supported private testing path when an updater excludes prereleases. Verify the exact commit, appropriate test-artifact checks and readback; disclose failed/unrun checks and runtime gaps. Never equate a prerelease with a stable release or deployment.
- Once the maintainer accepts the test update (or explicitly waives personal testing), run the project's required complete validation on the exact final stable candidate before release approval. Reuse exact successful evidence across fast-forwards; rerun affected checks if the candidate changes. Keep full validation mandatory for stable publication and retain all project-specific packaging, security, hardware, issue/PR and public-delivery gates. Run broader checks earlier when concrete risk requires them. Do not weaken tests, ignore known unsafe behavior, or skip an existing required artifact/safety check to speed up testing.
