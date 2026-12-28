# dotfiles
Dotfiles for Arch-Based distributions (used in Catchy and Arch).

> [!WARNING]
> This current dotfiles are work in process and a experiment to see how far can I reach using plain english with AI and some specific handmade modifications.
>
> In this case, this repo has been using an AGENTS.md file with some instructions to set up the enviroment. The program used was AGY (Antigravity by Gemini/Google) using the free suscription given to college students.
> 
> Any grave mistake is my fault, but this experiment is going to well to be just the experimental branch. Now main will work from there.

## RoadMap

> [!NOTE]
> This roadmap can change.

- [x] 0.1: Conventions
  - [x] Color Palette
  - [x] Nerd Font
  - [x] Visuals
  - [x] Keymap
- [x] 0.2: Window Manager
  - [x] Mango Implementation
  - [x] Appareance
  - [ ] Keybindings (Partially Completed)
  - [ ] Autostart (Partially Completed)
- [x] 0.3: Waybar
  - [x] Bar appareance
  - [x] Distribution Logo 
  - [x] Workspaces, Layout and App
  - [x] Date and Time
  - [x] Background Apps
  - [x] System Notifications
  - [ ] System Status (Internet, Volume, Mic, Bluetooth) (Partially Completed)
  - [x] Off button
- [ ] 0.4 Terminal
  - [x] Fish 
  - [x] Alacritty and Starship Appareance
  - [x] Status line and commands appareance 
  - [x] Fastfetch
  - [x] Input line
  - [ ] !Change to Kitty
- [ ] 0.5 File Manager
  - [x] fzf
  - [x] Yazi 
  - [x] Appareance
  - [ ] Configuration
- [ ] 0.6 App Manager
  - [ ] Rofi
  - [ ] Appareance
- [ ] 0.8 Neovim
  - [ ] nvim 
  - [ ] Basic configuration
  - [ ] Appareance
  - [ ] Plugin Manager (lazy.nvim)
  - [ ] treesitter
  - [ ] LSP languages (mason.nvim + mason-lspconfig.nvim)
  - [ ] Autopairs
  - [ ] File tree (Yazi implemented inside nvim)
  - [ ] git (inline git + lazygit)
  - [ ] Autocompletition
  - [ ] Keybindings (+ keybinding hint)
- [ ] 1.0 MangOS dotfiles
  - [ ] Integrity Check
  - [ ] Solve all partially completed
  - [ ] Bash Scripts to Install and Link
  - [ ] Wallpapers
  - [ ] Setup Images
  - [ ] Delete Old Noctalia Configuration

## Tools used

- [Atelier ASCII](https://atelier.eltand.com/#studio) made possible transformir the mango image to ascii 

## Fix

- The slider from the volume has a big gap, so it's kind of hard to use the slider, because if you are not fast enough it dissapears.
- The same for the off-buttons
- Currenly there's a preview image for yazi and fzf, but because I use alacritty the image are not rendered properly (pixelated previews). I find them good enough for now, but may be a key argument to change terminal
- When extracting from a compressed file, a lot of logs are written in screen. Search later if they can be erased
