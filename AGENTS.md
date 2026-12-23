# Experimental Configuration for CatchyOS

In this experimental branch we are going and try to make a setup for CatchyOS and Arch users, including window managers, clipboard, files managers, terminal (alacritty), neovim, fonts, waybar, greeter, etc. 

As an agent you must follow the guide in this AGENTS.md file. 

## 1. Previous Instructions

### 1.1 Savefile

- All changes must be made inside the dotfiles workspace, in the experimental branch. 
- In `.config`, the changes are applied through a symlink. In `.config`, a symlink via `ln -s` should be made, and all previous configurations must be backed by .bak directories if needed. If the directories can be rollback by `git`, then the .bak directories are not needed.
- Don't make commits yourself. The commits must be manually added by me to check code revision if I need to change the result. Make sure your changes are modular, because the prompts will also be.



