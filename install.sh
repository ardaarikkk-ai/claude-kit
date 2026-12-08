#!/bin/bash
# Ajanları ve skill'leri ~/.claude içine kurar (tüm projelerde geçerli olur)
set -e
K="$(cd "$(dirname "$0")" && pwd)"
C="${HOME}/.claude"
mkdir -p "$C/agents" "$C/skills"
cp -r "$K/agents/." "$C/agents/"
cp -r "$K/skills/." "$C/skills/"
echo "claude-kit kuruldu: $(ls "$K/agents" | wc -l) ajan, $(ls "$K/skills" | wc -l) skill -> $C"
