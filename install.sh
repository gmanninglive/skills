#!/usr/bin/env bash
# Install these skills for Claude Code, Codex and omp.
#
#   ./install.sh               install third-party skills and link custom ones
#   ./install.sh --dry-run     print what would change, change nothing
#   ./install.sh --custom-only skip the third-party install (no network)
#
# Settings the skills need (GitHub org, notes repos, issue team) go in
# $XDG_CONFIG_HOME/agent-skills/config.yml, default ~/.config/agent-skills/, never in this repo.
# The first install asks for them; pass them as env vars (STANDUP_GITHUB_OWNER, STANDUP_NOTES_REPOS,
# STANDUP_GIT_AUTHOR, STANDUP_ISSUE_TRACKER, VISUAL_REBUILD_MAIN_CHECKOUT, VISUAL_REBUILD_RUN_ROOT,
# VISUAL_REBUILD_ISSUE_TEAM) to skip the questions. Unset values are asked for by the skill itself.
# Logins and other secrets are never stored: skills ask for them at run time.
#
# Where each tool looks:
#   ~/.agents/skills  Codex and omp   (the canonical copy)
#   ~/.claude/skills  Claude Code     (symlinks into ~/.agents/skills)
#   ~/.codex/skills   Codex and omp   (left empty of these skills, so nothing loads twice)
#
# Third-party skills go through the `skills` CLI, which keeps ~/.agents/.skill-lock.json, so
# `npx skills update -g` still updates them. Custom skills are every folder in this repo with a
# SKILL.md, symlinked so an edit in the repo is live everywhere.
#
# A real folder already sitting where a link should go is removed if it matches this repo's copy
# (ignoring Codex's agents/ metadata), and moved to ~/.skills-backup/<timestamp>/ if it doesn't.

set -euo pipefail

SKILLS_CLI="${SKILLS_CLI:-skills@1.11.0}"

# Source repo, then the skills to install from it.
THIRD_PARTY=(
  "mattpocock/skills
    ask-matt grill-with-docs grilling implement tdd pr domain-modeling code-review research
    to-spec to-tickets to-questionnaire teach grill-me writing-for-agents triage implement-spec
    wizard retro
    codebase-design diagnosing-bugs prototype setup-matt-pocock-skills wayfinder"
)

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
AGENTS_DIR="$HOME/.agents/skills"
CLAUDE_DIR="$HOME/.claude/skills"
CODEX_DIR="$HOME/.codex/skills"
BACKUP_DIR="$HOME/.skills-backup/$(date +%Y%m%d-%H%M%S)"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/agent-skills"
CONFIG_FILE="$CONFIG_DIR/config.yml"

DRY_RUN=0
CUSTOM_ONLY=0
for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1 ;;
    --custom-only) CUSTOM_ONLY=1 ;;
    -h|--help) sed -n '2,28p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "Unknown option: $arg" >&2; exit 2 ;;
  esac
done

run() {
  echo "  $*"
  [ "$DRY_RUN" = 1 ] || "$@"
}

has_claude() { [ -d "$HOME/.claude" ] || command -v claude >/dev/null 2>&1; }
has_codex() { [ -d "$HOME/.codex" ] || command -v codex >/dev/null 2>&1; }
has_omp() { [ -d "$HOME/.omp" ] || command -v omp >/dev/null 2>&1; }

cli_agents() {
  local agents=""
  has_claude && agents="$agents claude-code"
  has_codex && agents="$agents codex"
  [ -n "$agents" ] || agents="universal"
  echo $agents
}

# Moves aside whatever occupies $dest so a link can go there.
clear_path() {
  local src="$1" dest="$2"
  if [ -L "$dest" ]; then
    run rm "$dest"
  elif [ -d "$dest" ]; then
    if diff -rq -x agents "$src" "$dest" >/dev/null 2>&1; then
      run rm -rf "$dest"
    else
      local backup="$BACKUP_DIR/${dest#"$HOME"/}"
      echo "  ! $dest differs from $src, backing it up to $backup"
      run mkdir -p "$(dirname "$backup")"
      run mv "$dest" "$backup"
    fi
  elif [ -e "$dest" ]; then
    echo "  ! $dest is a file, not a skill folder: leaving it, skipping this link" >&2
    return 1
  fi
}

link() {
  local src="$1" dest="$2"
  if [ -L "$dest" ] && [ "$(readlink "$dest")" = "$src" ]; then
    return
  fi
  clear_path "$src" "$dest" || return 0
  [ -d "$(dirname "$dest")" ] || run mkdir -p "$(dirname "$dest")"
  run ln -s "$src" "$dest"
}

# ask VAR "Question" [default]: env var wins, then the answer, then the default.
ask() {
  local var="$1" question="$2" default="${3:-}" answer=""
  eval "answer=\"\${$var:-}\""
  if [ -z "$answer" ] && [ -t 0 ] && [ "$DRY_RUN" = 0 ]; then
    printf '  %s%s: ' "$question" "${default:+ [$default]}" >&2
    read -r answer || answer=""
  fi
  eval "$var=\"\${answer:-\$default}\""
}

# key: value, or a commented-out key when the value is empty so the skill asks for it.
yaml_line() {
  if [ -n "$2" ]; then echo "  $1: $2"; else echo "  # $1:"; fi
}

yaml_list() {
  local item
  if [ -z "$2" ]; then echo "  # $1: []"; return; fi
  echo "  $1:"
  echo "$2" | tr ',' '\n' | while read -r item; do [ -n "$item" ] && echo "    - $item"; done
}

write_config() {
  echo "Settings in $CONFIG_FILE"
  if [ -f "$CONFIG_FILE" ]; then
    echo "  keeping the existing file; edit it to change a setting"
    return
  fi
  echo "  Leave an answer blank to have the skill ask when it needs it."
  ask STANDUP_GITHUB_OWNER "standup: GitHub org whose PRs count (blank for all)"
  ask STANDUP_NOTES_REPOS "standup: notes/docs repo paths whose commits count, comma-separated"
  ask STANDUP_GIT_AUTHOR "standup: your git author name" "$(git config user.name 2>/dev/null || true)"
  ask STANDUP_ISSUE_TRACKER "standup: issue tracker (linear or none)" "linear"
  ask VISUAL_REBUILD_MAIN_CHECKOUT "visual-rebuild: checkout kept on main for side-by-side runs (blank for <repo>-visual-main)"
  ask VISUAL_REBUILD_RUN_ROOT "visual-rebuild: folder for run directories (blank for <main checkout>/tmp/visual-rebuild)"
  ask VISUAL_REBUILD_ISSUE_TEAM "visual-rebuild: issue-tracker team key for specs and tickets"
  local body
  body="$(
    echo "# Settings for the skills installed from $REPO. Keep this file out of git."
    echo "# A commented-out key is unset: the skill asks for it when it needs it."
    echo
    echo "standup:"
    yaml_line github_owner "$STANDUP_GITHUB_OWNER"
    yaml_list notes_repos "$STANDUP_NOTES_REPOS"
    yaml_line git_author "$STANDUP_GIT_AUTHOR"
    yaml_line issue_tracker "$STANDUP_ISSUE_TRACKER"
    echo
    echo "visual-rebuild:"
    yaml_line main_checkout "$VISUAL_REBUILD_MAIN_CHECKOUT"
    yaml_line run_root "$VISUAL_REBUILD_RUN_ROOT"
    yaml_line issue_team "$VISUAL_REBUILD_ISSUE_TEAM"
  )"
  if [ "$DRY_RUN" = 1 ]; then
    echo "  would write:"; echo "$body" | sed 's/^/    /'
  else
    mkdir -p "$CONFIG_DIR"
    echo "$body" > "$CONFIG_FILE"
    echo "  wrote it"
  fi
}

make_data_dirs() {
  local dir
  for dir in "$CONFIG_DIR/g-review/authors" "$CONFIG_DIR/pr-browser-qa/projects"; do
    [ -d "$dir" ] || run mkdir -p "$dir"
  done
}

install_third_party() {
  echo "Third-party skills (via npx $SKILLS_CLI)"
  if ! command -v npx >/dev/null 2>&1; then
    echo "  ! npx not found: install Node, or rerun with --custom-only" >&2
    exit 1
  fi
  local entry source names
  for entry in "${THIRD_PARTY[@]}"; do
    source="$(echo "$entry" | head -n 1 | tr -d ' ')"
    names="$(echo "$entry" | tail -n +2 | tr -s ' \n' ' ')"
    # shellcheck disable=SC2046,SC2086
    run npx -y "$SKILLS_CLI" add "$source" -g -y -a $(cli_agents) -s $names
  done
}

install_custom() {
  echo "Custom skills from $REPO"
  local skill_md dir name
  for skill_md in "$REPO"/*/SKILL.md; do
    dir="$(dirname "$skill_md")"
    name="$(basename "$dir")"
    echo "- $name"
    link "$dir" "$AGENTS_DIR/$name"
    has_claude && link "$dir" "$CLAUDE_DIR/$name"
    if [ -e "$CODEX_DIR/$name" ] || [ -L "$CODEX_DIR/$name" ]; then
      clear_path "$dir" "$CODEX_DIR/$name" || true
    fi
  done
}

echo "Detected:$(has_claude && echo ' claude-code')$(has_codex && echo ' codex')$(has_omp && echo ' omp')"
[ "$DRY_RUN" = 1 ] && echo "Dry run: nothing will change."
[ "$CUSTOM_ONLY" = 1 ] || install_third_party
install_custom
write_config
make_data_dirs
[ -d "$BACKUP_DIR" ] && echo "Backups are in $BACKUP_DIR"
echo "Done."
