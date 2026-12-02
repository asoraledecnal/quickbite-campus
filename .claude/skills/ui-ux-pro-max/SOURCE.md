# Source

Copied from https://github.com/nextlevelbuilder/ui-ux-pro-max-skill (`.claude/skills/ui-ux-pro-max`, commit e59ff37, MIT) on 2026-11-18 after review:
scripts use the Python standard library only (no network, no shell commands); they write files only with `--persist` / `--preview`.

Local changes:
- Script paths changed from `${CLAUDE_PLUGIN_ROOT}/.claude/skills/ui-ux-pro-max/...` to `.claude/skills/ui-ux-pro-max/...` (run from the repo root).
- `scripts/tests/` left out.
- The repo's other skills (including one also named `design-system`) were NOT installed, to avoid clashing with this project's own `design-system` skill.

## How QuickBite uses it

- `docs/design-system.md` (QuickBite orange, Poppins + Noto Sans, 48 dp targets) is the source of truth. Do **not** run `--design-system --persist` or replace our colors/fonts with its suggestions without the team agreeing.
- Use it for: UX rule checks (`--domain ux`), Flutter guidance (`--stack flutter`), reviews against `references/pro-rules.md` before delivering a screen.
- Where its numbers differ from ours (e.g. 44 px touch targets), use the stricter one in `docs/design-system.md` (48 dp).
