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

# overwrite greeting
# potentially disabling fastfetch
#function fish_greeting
#    # smth smth
#end
