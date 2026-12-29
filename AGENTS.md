# Experimental Configuration for CatchyOS

In this experimental branch we are going and try to make a setup for CatchyOS and Arch users, including window managers, clipboard, files managers, terminal (alacritty), neovim, fonts, waybar, greeter, etc. 

As an agent you must follow the guide in this AGENTS.md file. 

## 0. Conventions

### 0.1 Fonts

- Use the GeistMono Nerd Font

### 0.2 Visuals

Mostly for bar and mangowl

- **Gaps**: Inner and outer gaps are 10px around/between windows.
- **Corners**: Corner radius s subtle 5px. The bar doesn't have corners. This works for mango, rofi, swaync and swaylock.
- **Height**: The top bar has a thickness of 35px
- **Transparency**: 
  - Bar, rofi and swaync are almost non-transparent (95%)
  - The terminal and lockscreen shares a subtle transparency (85%). Blur stays on. 
- **Animations**: on (zoom open/close, 100-400ms, 0ms focus)

### 0.3 Keybinding Scheme

- The movement is done by using the hjkl keys, that means, based on vim writing style.
- The primary key is SUPER
- Shortcuts are explain in detail on section 2.3

### 0.4 Apps

Each configuration for an app must have it's own config files in a directory called `<app>`, where `<app>` is the name of the app for it .config files. Then it must be linked by a symlink into the `~/.config/` files. Each app must be in the `install.sh` so that it links automatically.

### 0.5 Colorscheme
The canonical color palette lives in `theme/palette.toml` (**Warm Umber & Burnt Orange**).

- **Color Theory:** Warm Analogous core (Espresso Brown backgrounds -> Burnt Orange accents -> Yellowish-Beige foregrounds) balanced with Split-Complementary cool accents (Dark/Sage Green, Muted Teal/Slate) and Dusty Pink.
- **Primary Readability Rule:** For tasks involving constant reading or writing (terminals, Neovim, file managers, logs), always use **dark brown backgrounds** (`#1C1611` / `#241C16`) with **yellowish-beige text** (`#F2E5C6`, ~13:1 contrast). Reserve solid orange fills for compact UI indicators (active workspace pills, focused borders, badges), and use `#1C1611` text on top of solid orange fills (~6.2:1 contrast).

| Role | Token (`theme/palette.toml`) | Hex | Usage |
| :--- | :--- | :--- | :--- |
| Brown (Base / Surface) | `bg.base` / `bg.surface` | `#1C1611` / `#241C16` | Main & panel backgrounds |
| Brown (Elevated / Muted) | `bg.elevated` / `bg.muted` | `#2E241C` / `#3B2E24` | Popups, inactive borders/pills |
| Yellowish-Beige (Text) | `fg.primary` / `fg.secondary` | `#F2E5C6` / `#C7B698` | Primary & muted text |
| Beige (Icons) | `fg.icon` | `#E6D3B3` | Bar, launcher, & UI icons |
| White (Fallback) | `fg.white` | `#FAF4E8` | High-emphasis fallback |
| Orange (Strong / Fill / Soft) | `orange.strong` / `orange.fill` / `orange.soft` | `#E86A17` / `#E07D28` / `#F09B4E` | Borders (strong), active fills (fill), highlights (soft) |
| Orange (Tint) | `orange.tint` | `#4A2D18` | Subtle selection/pill background |
| Dark Green / Sage | `accents.green_dark` / `accents.green_text` | `#3E6B48` / `#7DA87B` | Badges/overlays (dark), code/ANSI green (sage) |
| Pink (Accent / Dark) | `accents.pink_accent` / `accents.pink_dark` | `#D9788C` / `#9E475B` | Special tags/keywords, rose fills |
| Ochre / Terracotta / Teal / Slate | `accents.yellow` / `red` / `teal` / `blue` | `#E2B154` / `#C94A38` / `#6D9490` / `#7E97A6` | Warnings, urgent/errors, ANSI cyan & blue |
| Purple | `accents.purple` | `#B088B8` | Root `user@host` indicator in terminal prompt |

## 1. Previous Instructions

### 1.1 Savefile

- All changes must be made inside the dotfiles workspace, in the experimental branch. 
- In `.config`, the changes are applied through a symlink. In `.config`, a symlink via `ln -s` should be made, and all previous configurations must be backed by .bak directories if needed. If the directories can be rollback by `git`, then the .bak directories are not needed.
- Don't make commits yourself. The commits must be manually added by me to check code revision if I need to change the result. Make sure your changes are modular, because the prompts will also be.
- The changes are going to be made in the following sections (for example, in some section there will be a mango focus, a alacritty focus, etc.)

## 1.2 Color Scheme

- For the following instructions, we must try to follow a color scheme that guarantees Readibility for usage. 
- The color scheme will be followed by various applications, such as mangoWL, the bar (not sure which one to use yet), alacritty, neovim, gretter, etc. So all plausible cases should be considered.
- The color scheme must follow an orange-brown scheme. The details are:
  - Orange: Used for important colorfills (such as workspaces in the bar or the border in the current window on mangoWL)
  - Brown: For backgrounds
  - Beige: For icons
  - Fonts should be in a yellowish/beige color, or in defect, white
  - Other colors are also available if they are used properly, such as green (dark green) or pink.
  - All fo these can have different grades based on the importance or personal preference. For example, a lighter orange can be used for workspaces fill color, while the border line have a stronger orange.
- For this purpose, there should be a file (css, .md, or another) that stores this convention for latter. If written in this file, write them in the section "ColorScheme" or "ColorPalette". It must follow color theory.
- If any change is made in the color pallete, made sure to change it inside theme and the documentatiion inside this file.

## 1.3 Main applications

- My linux values are:
  - Easy to use
  - Minimal stuff on screen
  - Keyboard max usage, minimize using the mouse.
  - Must be reliable
- My linux workflow uses the following app/services:
  - `kitty`: terminal
  - `mangowl`: Wayland compositor
  - `waybar`: Status bar
  - `obsidian`: Notetaking app
  - `yazi`: File manager
  - `neovim`: IDE / Text editor
  - `super-productivity`: Task manager
  - `brave`: Internet Browser
  - `vesktop`: Discord
  - `steam`: For gaming
  - `zathura`: pdf viewer
  - `imv`: Image viewer
  - `networkmanager`: Wifi and Internet Services.
  - `bluez`+`bluez-utils`: Bluetooth Services
  - `pipewire`+`wireplumber`+`pavucontrol`: Audio and volume
  - `brightnessctl`: Brigthness settings
  - `wlr-randr`+`gnome-keyring`+`xdg-desktop-portal`: Displays, keyring and portals
    - `xdg-desktop-portal-gtk`: file pickers
    - `xdg-desktop-portal-wlr`: screencast/screenshots
    - `xdg-desktop-portal-termfilechooser`: terminal file chooser
  - `swaync`: Notification Daemon
  - `polkit-gnome`: Polkit GUI Agent
  - `cliphist`+`wl-clipboard`: Clipboard and clipboard history
  - `rofi`: App launcher
  - `grim`+`slurp`: Screenshots
  - `swayidle`+`swaylock`: Screen-off lock with timers
  - `swaybg`: Wallpaper setter
  - `playerctl`: Media Keys 
  - `ouch`: extract files such as `.tar`, `.zip`...
- There should be a bash script that install these applications using yay. Call it `app_install.sh`
  - It should ask beforehand if you want to install it
  - Install minimal dependencies for working
  - Should update already installed services
- This step is before starting the modification of some apps in particular, so just have this considered, do not change any configuration of the applications right now. 

Alacritty was used until step 5. From here to step 5, all alacritty mentions should be ignored or changed to work in kitty.

## 2.0 Mango Configuration

We are going to be working use the modular structure in `mango` directory.

### 2.1 Colorscheme

Modify the colors in mango so that it follows the color conventions in 0.5

### 2.2 Visuals

Modify the appareance in mango so that it follows the visual conventions in 0.2. Some conventions:
- Even though the strong is for primary usage and soft is for secondary usage, we will consider toogling false fullscren as strong (primary usage) and the current window as secondary usage colors.

### 2.3 Keybindings

The keybindings have been modified manually. Things to consider:
- Even though the conventions said to use hjkl for the movement between windows/panels, I found it better to just use the arrow keys, so it will stay at that at the moment
- Clipboard, Mic mut, session exit, power, all-outputs screenshot, direct app binding and quit compositor will not have binding yet.
- While there's no file manager decided, the file manager doesn't have a binding.

### 2.4 Autostart

The autostart will be implemented after all apps are working well

## 3.0 Waybar implementation

Check if Waybar is installed correctly and the files works to start waybar (even though they are with a sway implementation, this will be changed later).

### 3.1 Visual bar

First, make the bar that follows the conventions from this file. This includes only the colors, line, and background. Do not change the visual configuration of the widgets/plugins that are on the bar (such as workspaces), they are going to be worked individually.

### 3.2 Widgets

The idea is to have the following widgets in order left to right. The elements inside a section are also ordered left to right.

- **Left**:
  - Image based on the distribution (currently, aceppts only CatchyOS) 
  - Workspaces
  - Mango Layout
  - Image of the current window app

- **Middle**:
  - A pill that contains:
    - Current date in format %Y-%m-%d or %F, that means for example today is 2026-12-24
    - Current hour, minute and second in format HH:MM:SS, for example 18:04:41
  - Actively run apps that doesn't close (I don't know the term), for example, vesktop still runs even if there's no window open. If vesktop is open, then the icon shows 

- **Rigth**:
  - Notification widget
  - A pill that includes the following:
    - Volume Indicator (the symbol and volume percentage)
    - Symbol that indicates if the miic is muted or not
  - Power button that lets select between power off, lockdown or sleep mode.

We are going to work one by one, so don't include them directly until we go to that widget section. If we need an script in python, bash, or any other language, create it in the folder `waybar/scripts`

Each widget should have like a "bubble" or "circle" that contains it. This refers to a pill. If a pill is indicated, then the widgets inside are contained inside the same bubble. Only include the pill if explicit stated.

#### 3.2.1 Distribution Logo

For the diistribution logo, make an exec script that reads ID=, so that it makes easy to support other distros layer. You can use the image from `usr/share/icons/cachyos.svg`. 

#### 3.2.2 Workspaces

Consider the following rules:

- Workspaces widget doesn't have a pill
- Each workspace should be a circle. 
  - If the workspace is in current usage, the circle transform into a pill horizontally, with a color green.
  - If the workspace is not in usage, but it has content in it, then it must be a color (could be yellow)
  - If the workspace is not in usage and it doesn't have any content, then the color must be a dulled color. 
  - The circles are not tagged

Take as reference the image in `source/references` as a reference, but still follow the conventions defined earlier.

#### 3.2.3 Mango Layout

For the Mango layout, make it that it looks similar to the active pill in workspaces, but with a different color that any of the workspaces appareances and includes the abbreviation of the layout. 

#### 3.2.4 Current selected window

The next widget should put the image of the current app been selected (in the `source/references` it was Alacritty). If there's no app or the app doesn't have an image, it must be a pill. The pill will contain the image in both cases (image or not).

#### 3.2.5 Date and Clock

The widget should be a date in the format Year-Month-Day (ex: 2026-12-25) and Hour (ex: 02:00:00). They both have to be in the same pill.

#### 3.2.6 Background Apps

The widget should be a pill that contains the active apps. If there's no active apps, then the pill should not be visible. The apps should be in the center of the pill, and expand if there more active apps in the background. Examples of background apps are Vesktop.

#### 3.2.7 Wifi

The widget should be a symbol of no wifi, a symbol of cable wifi and a symbol of wifi. When pressed, it should open the internet manager to see. Contain it in a pill

#### 3.2.8 Notification 

The notification widget should be the typical symbol for notifications. If possible, a little number with the current notifications not readed. If more than 9 notifications are in place, then use the symbol "*". 

When clicked, a list of the notifications should be listed and be able to click them or ignore them.

Because of the limitations, use swaync in the implementation, replacing mako

#### 3.2.9 Volume and Mic Indicator

This pill contains two widgets:
  - First one is the volume symbol that indicates the volume level along with the percentage. If pressed, a volume modifier (if possible, an slider with jumps of 5% from 0 to 100). 
  This one has to be made by a python scripts using gtk3 and gtk-layer-shell popup
  It also supports mouse-wheel scrolling with step of 5%.
  - The second is a microphone symbol. If the microphone is muted, a muted symbol appears.


#### 3.2.10 Off Button

This pill contains only a power off button. When pressed, a little section with other three buttons to select:
  - Lockdown the computer
  - Sleep mode
  - Turn Off mode
Each button should have the same pill form as the other one-text pills (such as notifications) but with a bottom text outside out of the pill indicating the usage. The menu is popped like the volume indicator.

## 4.0 Terminal

For the terminal, the tools are:
- Fish
- Starship
- Alacritty

#### 4.0.1 Starship

Add startship to listed tools to install

#### 4.0.2

Add the symlink implementation for fish, starship and alacritty.

### 4.1 Alacritty

In this step we are going to work towards the appareance of alacritty. 
- Alacritty should follow the colors conventions from this file
- Change the font from the first one to GeistMono Nerd Font.
- Set the opacity to 0.85.

### 4.2 Commands appareance

For the terminal, consider the reference to `terminal-mango` and `devaslife-terminal` inside `sources/references`. We are working specifically on the appareance for the terminal. 

Each line of command consists of three sections:
- Status line: Includes information about the current user and pc, git branch and working directory. In the right side includes relevant information.
- Input line: Includes the logo of the current setup.

The specifics are in the next subheaders, but consider that these follows colors conventiion from the file.

#### 4.2.1 Status Line

The status line should follow: `[<user>@<pcname> <wd>] <gitsymbol> <git branch>`

- `<user>@<pcname>` is the current user and pc name. It should have three colors: 
  - green if is a normal user
  - purple if it's root
  - pink if is SSH
- `<wd>` is the current working directory. It must start from ~, except if it's higher, then it must start from root
- `gitsymbol` is the git symbol from the nerd font and `<git branch>` is the current branch. If the directory doesn't have a git, then both of these doesn't show

From the right side, the line should follow `<cmd-duration> <status>`
  - `<cmd-duration>`: Indicates the duration for commands that takes more than two seconds
  - `<status>`: Indicates a non-zero exitt code. Use terracotta color

#### 4.2.2 Input Line

The input line should have the curved line that connects the status line and input line, similar looking to the one in `terminal-mango`. 

Then, at the end of the line (currently a rightarrow) should be the logo of the current distribution (using nerd-font). If the logo is not available, then it should be the linux logo or penguin if doesn't exist.

### 4.3 Fastfetch

Fastfetch was implemented manually. The modules are already selected

## 5.0 File Manager

For the file manager, it concluded that it will be yazi. Implement yazi to be downloaded with the install.sh and app_install.sh, respectively. 

### 5.1 fzf

Before implementing the file manager, we are going to implement fzf to use them later to search. Implement fzf to be included in the install.sh and app_insttall.sh, respectively

#### 5.1.1 Appareance

Now with fzf installed, implement the color palette and conventions mentioned in this file

#### 5.1.2 Preview

Implement a `preview.sh` bash sript in `fzf` that makes a preview of the content in the file. This is a small MIME/extension. Then wire the file into fish via `FZF_CTRL_T_OPTS` and `FZF_ALT_C_OPTS` so preview shows automatically for file and directory searches.

The tools tto be used are:
- `bat`: Preview for text and code
- `eza`: Preview for directories using `eza --tree --level=2 --color=always`
- `jq`: Preview for json files colored using `jq -C .`
- `file`: Preview for file fallback (binaries).
- `pdftotext`: Preview for pdfs if supported.

Open images and pfds in external viewer when visual inspection is needed. For this purpose you can use `zathura` in cases of pdf and `imv` for images.

skip native pixel images preview for the moment.

### 5.2 Appareance

In yazi, first is going to implement theme.toml to configure the color scheme. The color scheme should follow the conventions defined in this file. 

It also must follow the next properties:
- Hidden files (.) should be showed always without the need to toggle it with .
- Files should indicate at the right side (inside the section of the current files) the size and last edited date and time

Each file depending of the type should have different colors. Specifically:
- Directories: soft orange (bold; icons in strong orange)
- Executables: sage green
- Images: warm yellow
- Audio / video: dusty purple
- Archives (.zip, .tar, etc.): dusty pink
- Documents (.pdf, .doc, .rtf): muted teal
- Empty files: muted beige
- Common files: yellowish-beige
- Broken Symlinks / dummy entries: white text on terracotta red brackground

This colors are written in english, but must key-value into the color scheme defined earlier. If a color defined here is not on the pallete, change it to the nearest color that is iin the color scheme. 

The color scheme should also be applied to the code previews. Define it using a `.tmTheme` file

Implement `chafa` to see quick low-res inline image previews in fzf and yazi.

### 5.3 Configuration

In yazi, define to open files:
- `zathura`: Pdfs
- `imv`: Images
- `nvim`: text and code

Keybindings changes are:
- `gi` to open lazygit in the current git's repository

We are going to implement the plugins:
- `chafa.yazi`: Previews image using chafa (installed in step 5.2)
- `ouch.yazi`: Preview, compression of files and decompress using ouch

## x.1: Kitty 

Because of the improvements found using kitty, we will use it instead of alacritty.

### x.1.1 Kitty Configuration

Port the alacritty.toml configuration of color scheme, geistmono nerd font, appareance, etc to kitty in file `kitty/kitty.conf`.

Make also so that install.sh (or app_install.sh) links kitty to .config

### x.1.2 Preview Images

In `yazi`, preview images has been solved.

In `fzf`, implement so that it doesn't use chafa anymore.

### x.1.3 Removal of Alacritty

Remove `alacritty` from both scripts, and add `kitty` into them.

## 6.0 Rofi (App manager)

For the app manager, we are using rofi.

### 6.1 Appareance

Make rofi to:
- Have the appareance of the color scheme defined in this file
- Each app must have the icon with them
- Apps definition (for example; brave shows "(Browser)" ) should appear

### 6.2 Sections

In rofi, it should be possible to selec between two types of searches
- `drun`: Desktop applications launcher that reads `.desktop` files)
- `run` Command runner that finds executables binaries in $PATH

These should be represented by two buttons. By default, rofi opens in drun mode, but it can be changed using ALT+T.
