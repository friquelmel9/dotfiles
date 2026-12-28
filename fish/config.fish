source /usr/share/cachyos-fish-config/cachyos-config.fish

# Starship prompt (config lives in ~/.config/starship/starship.toml per AGENTS.md 0.4)
if set -q XDG_CONFIG_HOME
    set -gx STARSHIP_CONFIG "$XDG_CONFIG_HOME/starship/starship.toml"
else
    set -gx STARSHIP_CONFIG "$HOME/.config/starship/starship.toml"
end

if type -q starship
    starship init fish | source
end

# Fzf confi (config lives in ~/.config/fzf/config per AGENTS.md 0.4)
set -l fzf_config_dir "$HOME/.config/fzf"
if set -q XDG_CONFIG_HOME
    set fzf_config_dir "$XDG_CONFIG_HOME/fzf"
end
set -gx FZF_DEFAULT_OPTS_FILE "$fzf_config_dir/fzfrc"

set -l fzf_preview "$fzf_config_dir/preview.sh"
if test -x "$fzf_preview"
	set -gx FZF_CTRL_T_OPTS "--preview '$fzf_preview {}' --preview-window=right:60%:wrap --bind 'ctrl-o:execute-silent($fzf_preview --open {})'"
	set -gx FZF_ALT_C_OPTS "--preview '$fzf_preview {}' --preview-window=right:60%:wrap"
end

if type -q fzf
	fzf --fish | source
end

# Yazi function from https://yazi-rs.github.io/docs/quick-start/
function yazi
	set tmp (mktemp -t "yazi-cwd.XXXXXX")
	command yazi $argv --cwd-file="$tmp"
	if read -z cwd < "$tmp"; and [ "$cwd" != "$PWD" ]; and test -d "$cwd"
		builtin cd -- "$cwd"
	end
	command rm -f -- "$tmp"
end

# overwrite greeting
# potentially disabling fastfetch
#function fish_greeting
#    # smth smth
#end
