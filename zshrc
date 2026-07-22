# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

ZSH=$HOME/.oh-my-zsh

# Using Powerlevel10k theme
ZSH_THEME="powerlevel10k/powerlevel10k"

# Useful oh-my-zsh plugins for Le Wagon bootcamps
plugins=(git gitfast last-working-dir common-aliases sublime history-substring-search pyenv zsh-syntax-highlighting zsh-autosuggestions)

# (macOS-only) Prevent Homebrew from reporting - https://github.com/Homebrew/brew/blob/master/docs/Analytics.md
export HOMEBREW_NO_ANALYTICS=1

# Actually load Oh-My-Zsh
source "${ZSH}/oh-my-zsh.sh"
unalias rm # No interactive rm by default (brought by plugins/common-aliases)

# Load rbenv if installed (to manage your Ruby versions)
export PATH="${HOME}/.rbenv/bin:${PATH}" # Needed for Linux/WSL
type -a rbenv > /dev/null && eval "$(rbenv init -)"

# Load pyenv (to manage your Python versions)
export PATH="${HOME}/.pyenv/bin:${PATH}" # Needed for Linux/WSL
export PYENV_VIRTUALENV_DISABLE_PROMPT=1 # https://github.com/pyenv/pyenv-virtualenv/issues/135
type -a pyenv > /dev/null && eval "$(pyenv init -)" && eval "$(pyenv virtualenv-init -)" && RPROMPT+='[🐍 $(pyenv_prompt_info)]'

# Load nvm (to manage your node versions)
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion

# Call `nvm use` automatically in a directory with a `.nvmrc` file
autoload -U add-zsh-hook
load-nvmrc() {
  local node_version="$(nvm version)"
  local nvmrc_path="$(nvm_find_nvmrc)"

  if [ -n "$nvmrc_path" ]; then
    local nvmrc_node_version=$(nvm version "$(cat "${nvmrc_path}")")

    if [ "$nvmrc_node_version" = "N/A" ]; then
      nvm install
    elif [ "$nvmrc_node_version" != "$node_version" ]; then
      nvm use --silent
    fi
  elif [ "$node_version" != "$(nvm version default)" ]; then
    nvm use default --silent
  fi
}
add-zsh-hook chpwd load-nvmrc
load-nvmrc

# Rails and Ruby uses the local `bin` folder to store binstubs.
# So instead of running `bin/rails` like the doc says, just run `rails`
# Same for `./node_modules/.bin` and nodejs
export PATH="./bin:./node_modules/.bin:${PATH}:/usr/local/sbin"

# Store your own aliases in the ~/.aliases file and load the here.
[[ -f "$HOME/.aliases" ]] && source "$HOME/.aliases"

# Encoding stuff for the terminal
export LANG=en_US.UTF-8
export LC_ALL=en_US.UTF-8
export EDITOR="cursor --wait"
export VISUAL="cursor --wait"
export BUNDLER_EDITOR="cursor --wait"
export PATH="$PATH:$HOME/code/kkurcz/flutter/bin"

lb() {
    local count=${1:-10}  # Default to 10 if no argument is provided
    git branch --sort=-committerdate | head -"$count"
}
export PATH="$PWD/db/scripts/bash:$PATH"

# Added by Windsurf
export PATH="/Users/kev/.codeium/windsurf/bin:$PATH"

# Added by Antigravity
export PATH="/Users/kev/.antigravity/antigravity/bin:$PATH"
export PATH="$HOME/.local/bin:$PATH"

# ============================================================================
# Claude Code + Git Worktree iTerm2 Setup
# ============================================================================

# Initialize Starship prompt (disabled - using Powerlevel10k)
# eval "$(starship init zsh)"

# --------------------------------------------------------------------------
# iTerm2 Shell Integration (for status bar custom variables)
# --------------------------------------------------------------------------
test -e "${HOME}/.iterm2_shell_integration.zsh" && source "${HOME}/.iterm2_shell_integration.zsh"

# Function to set iTerm2 user variables (visible in status bar)
function iterm2_set_user_var() {
  printf "\033]1337;SetUserVar=%s=%s\007" "$1" $(echo -n "$2" | base64)
}

# --------------------------------------------------------------------------
# Worktree Name Detection
# --------------------------------------------------------------------------
function update_worktree_name() {
  if git rev-parse --is-inside-work-tree &>/dev/null; then
    local git_root=$(git rev-parse --show-toplevel 2>/dev/null)
    export WORKTREE_NAME=$(basename "$git_root")
    iterm2_set_user_var WORKTREE_NAME "$WORKTREE_NAME"
  else
    unset WORKTREE_NAME
    iterm2_set_user_var WORKTREE_NAME ""
  fi
}

# Update worktree name on directory change
add-zsh-hook chpwd update_worktree_name
update_worktree_name  # Run on shell startup

# --------------------------------------------------------------------------
# iTerm2 Tab Title Functions
# --------------------------------------------------------------------------
# Set custom tab title: title "my-task"
function title() {
  echo -ne "\033]0;$1\007"
}

# Auto-update tab title with branch name
function update_tab_title() {
  local branch=""
  local dir_name=""

  if git rev-parse --is-inside-work-tree &>/dev/null; then
    branch=$(git symbolic-ref --short HEAD 2>/dev/null || git rev-parse --short HEAD 2>/dev/null)
    dir_name=$(basename $(git rev-parse --show-toplevel))
  else
    dir_name=$(basename "$PWD")
  fi

  if [[ -n "$CLAUDE_TASK" ]]; then
    title "${dir_name} [${branch}] | ${CLAUDE_TASK}"
  elif [[ -n "$branch" ]]; then
    title "${dir_name} [${branch}]"
  else
    title "${dir_name}"
  fi
}

# Hook to update title on directory change and before each prompt
add-zsh-hook chpwd update_tab_title
add-zsh-hook precmd update_tab_title

# --------------------------------------------------------------------------
# Claude Task Management
# --------------------------------------------------------------------------
# Set Claude task label: claude_task "feat-listing-runs"
function claude_task() {
  export CLAUDE_TASK="$1"
  iterm2_set_user_var CLAUDE_TASK "$CLAUDE_TASK"
  update_tab_title
  echo "Claude task set to: $CLAUDE_TASK"
}

# Clear Claude task
function claude_task_clear() {
  unset CLAUDE_TASK
  iterm2_set_user_var CLAUDE_TASK ""
  update_tab_title
  echo "Claude task cleared"
}

# --------------------------------------------------------------------------
# Git Worktree Helpers
# --------------------------------------------------------------------------
# Create worktree with .env.local, .venv symlink, and Vercel linking
# Usage: gwtnew <repo> <worktree-name>
function gwtnew() {
  local repo="${1:?Usage: gwtnew <repo> <worktree-name>}"
  local name="${2:?Usage: gwtnew <repo> <worktree-name>}"
  local target="../${repo}-${name}"
  local main_repo="$(pwd)"

  git worktree add "$target" -b "feat/${name}" || return 1

  # Copy .env.local from main repo
  if [[ -f ".env.local" ]]; then
    cat .env.local > "${target}/.env.local"
    echo "✓ Copied .env.local"
  fi

  # Symlink .venv to main repo's venv (avoids duplication)
  if [[ -d ".venv" ]]; then
    ln -s "../${repo}/.venv" "${target}/.venv"
    echo "✓ Symlinked .venv -> ../${repo}/.venv"
  fi

  # Copy .vercel/project.json to link to same Vercel project
  if [[ -d ".vercel" && -f ".vercel/project.json" ]]; then
    mkdir -p "${target}/.vercel"
    cat .vercel/project.json > "${target}/.vercel/project.json"
    echo "✓ Linked to same Vercel project"
  fi

  cd "$target"
}

# Create new worktree for an issue: wt_new 123
# Handles .env.local, .venv symlink, and Vercel project linking
function wt_new() {
  local issue_num="$1"
  local main_repo=$(git rev-parse --show-toplevel)
  local base_dir=$(dirname "$main_repo")
  local repo_name=$(basename "$main_repo" | sed 's/-wt-.*//' | sed 's/-issue-.*//')
  local worktree_dir="${base_dir}/${repo_name}-issue-${issue_num}"
  local branch_name="feat/issue-${issue_num}"

  if [[ -z "$issue_num" ]]; then
    echo "Usage: wt_new <issue-number>"
    return 1
  fi

  echo "Creating worktree at: $worktree_dir"
  echo "Branch: $branch_name"
  git worktree add "$worktree_dir" -b "$branch_name" || return 1

  # Copy .env.local from main repo
  if [[ -f "${main_repo}/.env.local" ]]; then
    cat "${main_repo}/.env.local" > "${worktree_dir}/.env.local"
    echo "✓ Copied .env.local"
  fi

  # Symlink .venv to main repo's venv (avoids duplication)
  if [[ -d "${main_repo}/.venv" ]]; then
    ln -s "../${repo_name}/.venv" "${worktree_dir}/.venv"
    echo "✓ Symlinked .venv -> ../${repo_name}/.venv"
  fi

  # Copy .vercel/project.json to link to same Vercel project
  if [[ -d "${main_repo}/.vercel" && -f "${main_repo}/.vercel/project.json" ]]; then
    mkdir -p "${worktree_dir}/.vercel"
    cat "${main_repo}/.vercel/project.json" > "${worktree_dir}/.vercel/project.json"
    echo "✓ Linked to same Vercel project"
  fi

  cd "$worktree_dir"
}

# List all worktrees: wt_list
function wt_list() {
  git worktree list
}

# Remove a worktree: wt_remove <path>
function wt_remove() {
  local worktree_path="$1"
  if [[ -z "$worktree_path" ]]; then
    echo "Usage: wt_remove <worktree-path>"
    echo "Current worktrees:"
    git worktree list
    return 1
  fi
  git worktree remove "$worktree_path"
}

# --------------------------------------------------------------------------
# Quick Navigation Aliases
# --------------------------------------------------------------------------
alias wt="git worktree"
alias wtl="git worktree list"

# --------------------------------------------------------------------------
# Resource Monitoring (optional - for status bar scripts)
# --------------------------------------------------------------------------
# These functions can be called by iTerm2 status bar scripts
function cpu_load() {
  top -l 1 | grep "CPU usage" | awk '{print $3}'
}

function mem_usage() {
  memory_pressure | grep "System-wide memory free percentage" | awk '{print 100-$5"%"}'
}

# --------------------------------------------------------------------------
# Process Killers
# --------------------------------------------------------------------------
# Kill all Next.js dev servers
killnext() {
  local pids=$(pgrep -f "next-server")
  if [[ -n "$pids" ]]; then
    echo "Killing Next.js processes: $pids"
    echo "$pids" | xargs kill
  else
    echo "No Next.js servers running"
  fi
}

# Kill anything on port 3000
kill3000() {
  local pids=$(lsof -ti:3000)
  if [[ -n "$pids" ]]; then
    echo "Killing processes on port 3000: $pids"
    echo "$pids" | xargs kill
  else
    echo "Nothing running on port 3000"
  fi
}

# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

# Kill node processes (vitest, test runners, dev servers)
alias killnode='pkill -f vitest; pkill -f "node.*test"; pkill -f next; pkill -f "pnpm.*dev"; lsof -ti:3000,3001 | xargs kill -9 2>/dev/null; echo "Killed test/dev processes + freed ports 3000/3001"'

# pnpm
export PNPM_HOME="/Users/kev/Library/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME:"*) ;;
  *) export PATH="$PNPM_HOME:$PATH" ;;
esac
# pnpm end
export DEVELOPER_ID_APPLICATION="Developer ID Application: KEVIN KURCZ-SEITZ (48A2KJUXF9)"
export AC_NOTARY_PROFILE="AC_NOTARY"

# >>> BridgeSpace shell integration >>>
# BridgeSpace emits OSC 133 semantic prompt markers so its AI inline
# autocomplete can tell when you are typing vs when a command is
# running. Safe to delete this block — it only adds precmd/preexec
# hooks. Unset BRIDGESPACE_SHELL_INTEGRATION to disable at runtime.
if [[ -o interactive && "${BRIDGESPACE_SHELL_INTEGRATION:-1}" != "0" ]]; then
  __bridgespace_prompt_start() { printf '\e]133;A\a'; }
  __bridgespace_command_start() { printf '\e]133;C\a'; }
  autoload -Uz add-zsh-hook 2>/dev/null
  if (( ${+functions[add-zsh-hook]} )); then
    add-zsh-hook precmd __bridgespace_prompt_start 2>/dev/null
    add-zsh-hook preexec __bridgespace_command_start 2>/dev/null
  fi
fi
# <<< BridgeSpace shell integration <<<
