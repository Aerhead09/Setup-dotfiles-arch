#
# ~/.bashrc — Arch Linux (ASUS TUF Gaming F15 FX506HEB)
#

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

# Tambahkan ~/.local/bin ke PATH (untuk skrip seperti arch-up)
case ":$PATH:" in
    *":$HOME/.local/bin:"*) ;;
    *) export PATH="$HOME/.local/bin:$PATH" ;;
esac

# History rapi
HISTSIZE=10000
HISTFILESIZE=20000
HISTCONTROL=ignoreboth:erasedups
shopt -s histappend

# Alias modern (eza, bat, grep)
if command -v eza >/dev/null 2>&1; then
    alias ls='eza --icons --group-directories-first'
    alias ll='eza -lh --icons --group-directories-first --git'
    alias la='eza -lah --icons --group-directories-first --git'
    alias lt='eza --tree --level=2 --icons'
else
    alias ls='ls --color=auto'
fi

if command -v bat >/dev/null 2>&1; then
    alias cat='bat --paging=never'
fi

alias grep='grep --color=auto'
alias lg='lazygit'

# Wrapper yazi: tekan `y` agar pindah folder saat keluar yazi
function y() {
    local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
    yazi "$@" --cwd-file="$tmp"
    IFS= read -r -d '' cwd < "$tmp"
    [ -n "$cwd" ] && [ "$cwd" != "$PWD" ] && builtin cd -- "$cwd"
    rm -f -- "$tmp"
}

# Prompt & smart cd
command -v starship >/dev/null 2>&1 && eval "$(starship init bash)"
command -v zoxide >/dev/null 2>&1 && eval "$(zoxide init bash)"
[ -f /usr/share/fzf/key-bindings.bash ] && source /usr/share/fzf/key-bindings.bash
[ -f /usr/share/fzf/completion.bash ] && source /usr/share/fzf/completion.bash

# Tampilkan Fastfetch sekali saat buka terminal baru (kecuali di dalam subshell kecil)
if command -v fastfetch >/dev/null 2>&1 && [[ -z "${NVIM:-}" ]]; then
    fastfetch
fi
