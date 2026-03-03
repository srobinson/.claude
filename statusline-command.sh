#!/bin/bash

# Read JSON from stdin
json=$(cat)

# Directory (replace home with ~)
dir="${PWD/#$HOME/~}"

# Git info
git_info=""
if git rev-parse --is-inside-work-tree &>/dev/null 2>&1; then
  branch=$(git branch --show-current 2>/dev/null)
  if [ -n "$branch" ]; then
    if git diff --quiet 2>/dev/null && git diff --cached --quiet 2>/dev/null; then
      git_info="$branch ✓"
    else
      git_info="$branch ✗"
    fi
  fi
fi

# Parse with jq
model=$(echo "$json" | jq -r '.model.display_name // "unknown"')

# Context = input_tokens + cache_creation + cache_read
input_tokens=$(echo "$json" | jq -r '.context_window.current_usage.input_tokens // 0')
cache_create=$(echo "$json" | jq -r '.context_window.current_usage.cache_creation_input_tokens // 0')
cache_read=$(echo "$json" | jq -r '.context_window.current_usage.cache_read_input_tokens // 0')
window_size=$(echo "$json" | jq -r '.context_window.context_window_size // 0')

current_tokens=$((input_tokens + cache_create + cache_read))

if [ "$window_size" -gt 0 ] 2>/dev/null; then
  percent=$((current_tokens * 100 / window_size))
  tokens="${percent}%"
else
  tokens="0%"
fi

# Cost
cost_raw=$(echo "$json" | jq -r '.cost.total_cost_usd // 0')
cost=$(printf '$%.2f' "$cost_raw")

# Lines changed
lines_added=$(echo "$json" | jq -r '.cost.total_lines_added // 0')
lines_removed=$(echo "$json" | jq -r '.cost.total_lines_removed // 0')
lines="+${lines_added} -${lines_removed}"

# Build output
output="$dir"
[ -n "$git_info" ] && output="$output | $git_info"
output="$output | $model | $tokens | $cost | $lines"

echo "$output"
