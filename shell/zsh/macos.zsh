# =============================================================================
# macOS-only zsh config. Loader sources this only when $OSTYPE == darwin*, and
# BEFORE common.zsh (so Homebrew/tool PATHs are set before common's fzf/nvim/
# kubectl detection). Completions that need compinit/bashcompinit are zsh-defer'd
# so they run after common.zsh has initialized them.
# =============================================================================

# PATH
export PATH="$PATH:/opt/homebrew/bin"
export PATH="$PATH:/Users/zachkysar/.lmstudio/bin"
export PATH="$PATH:/Users/zachkysar/Library/Python/3.9/bin"
export PATH="$PATH:/Applications/Visual Studio Code.app/Contents/Resources/app/bin"

# Homebrew completions (same line `brew shellenv` emits). Without it zsh falls
# back to its own stale copies, e.g. a _rclone that can't complete remote folders.
fpath[1,0]="/opt/homebrew/share/zsh/site-functions"

# Google Cloud SDK
source '/opt/homebrew/share/google-cloud-sdk/path.zsh.inc'
zsh-defer source '/opt/homebrew/share/google-cloud-sdk/completion.zsh.inc'

# Aliases (Homebrew-versioned / macOS apps)
alias python='python3.11'
alias pip='pip3.11'
alias gyroflow="/Applications/Gyroflow.app/Contents/MacOS/gyroflow"

# NAS toolbox entry (rides existing ssh zachnas + passwordless sudo).
# Full docker path: Container Manager's binary isn't on sudo's secure_path.
nas() {
  local enter="sudo /usr/local/bin/docker exec -it -u 1026:100 -w /volume1/homes/zachkysar toolbox toolbox-login"
  # Start the container if it's stopped (restart policy won't after a manual stop).
  if ! ssh zachnas 'd="sudo -n /usr/local/bin/docker"
    [ "$($d inspect -f "{{.State.Running}}" toolbox)" = true ] && exit 0
    echo "nas: toolbox was stopped, starting it..." >&2
    $d start toolbox >/dev/null'; then
    echo "nas: can't reach the NAS or start the toolbox (see error above)." >&2
    return 1
  fi
  if [ "$1" = "--bare" ]; then ssh -t zachnas "$enter"; return; fi
  local f="/dev/shm/toolbox-secrets.$$.$RANDOM.env"
  dots keys nas-env | ssh zachnas "sudo /usr/local/bin/docker exec -i -u 1026:100 toolbox sh -c 'umask 077; cat > $f'"
  if [ "${pipestatus[1]}" -ne 0 ] || [ "${pipestatus[2]}" -ne 0 ]; then
    echo "nas: no secrets injected (Keychain locked?). Use 'nas --bare' for a secret-less shell." >&2
    ssh zachnas "sudo /usr/local/bin/docker exec -u 1026:100 toolbox rm -f $f" 2>/dev/null
    return 1
  fi
  ssh -t zachnas "$enter $f"
}
# One way in: typing `ssh zachnas` (or `ssh zachnas claude ...`) prints the right
# command instead of connecting, since the raw DSM shell has no claude or dotfiles.
# Other commands and piped I/O are untouched, so scripts keep working.
# For the raw DSM shell (e.g. toolbox is down): `command ssh zachnas`.
ssh() {
  if [[ "$1" == zachnas && -t 0 && -t 1 ]] && [[ $# -eq 1 || "$2" == claude || "$2" == "claude "* ]]; then
    echo "Not connected. Use the toolbox instead:" >&2
    echo "  nas" >&2
    [[ $# -gt 1 ]] && echo "  ${*:2}    (once inside)" >&2
    echo "Raw NAS shell: command ssh zachnas" >&2
    return 1
  fi
  command ssh "$@"
}
alias nas-update="ssh -t zachnas 'sudo /usr/local/bin/docker exec -u 1026:100 toolbox sh -lc \"git -C \$HOME/projects/dotfiles pull --ff-only && \$HOME/projects/dotfiles/bin/link\"'"

# Environment
export FAKE_LMSTUDIO_KEY=123
export OLLAMA_MAX_LOADED_MODELS=2
export CLAUDE_MEM_MODEL=claude-haiku-4-5
export RCLONE_CONFIG_B2_TYPE=b2
export RCLONE_CONFIG_GDRIVE_TYPE=drive
export RCLONE_CONFIG_GDRIVE_SCOPE=drive.readonly
# Immich on the NAS, via Tailscale MagicDNS short name (works on and off LAN).
export IMMICH_URL=http://zachnas:2283

# Secrets — macOS Keychain (populated by `dots keys sync`)
_load_keychain_secrets() {
  local _name _val
  while IFS= read -r _name; do
    [ -z "$_name" ] && continue
    _val=$(security find-generic-password -s "$_name" -a "$USER" -w 2>/dev/null) || continue
    [ -n "$_val" ] && export "$_name=$_val"
  done < "$HOME/.dotfiles-keychain-names"
}
[ -f "$HOME/.dotfiles-keychain-names" ] && zsh-defer _load_keychain_secrets


# GitHub Issue Manager completion
if [ -f /Users/zachkysar/git/claude-tools/gh-issue-manager/completions/gh-issue-manager.zsh ]; then
  source /Users/zachkysar/git/claude-tools/gh-issue-manager/completions/gh-issue-manager.zsh
fi

# Dotfiles drift nag
[ -x "$HOME/projects/dotfiles/bin/doctor" ] && zsh-defer -1 -2 "$HOME/projects/dotfiles/bin/doctor" --quiet

# Claude writes bash-style commands, so make its zsh behave like bash
[[ -n "$CLAUDECODE" ]] && setopt no_nomatch sh_word_split
