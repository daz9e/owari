<div align="center">
    <img src="assets/owari.svg" alt="Owari logo" width="128">
    <h1>Owari</h1>
    <p>A niri desktop with a Material shell built on Quickshell, for NixOS.</p>
</div>

Owari (終わり, "the end") is a set of dotfiles whose main part is a custom graphical shell:
bar, sidebars, overview, lock screen, settings app and more. It is not a system setup
script: graphics drivers, zram and the like are up to you.

## Features

- **Material themes**: pick a wallpaper and the whole desktop follows its colors
- **Overview**: open apps, workspaces and search in one place
- **AI**: Gemini, Ollama and others in the sidebar
- **Tools**: screen translation, text recognition, Google Lens, recording
- **Voice dictation** and a matching **login screen**

## Installation

Owari is a flake with NixOS and home-manager modules, see [nix/README.md](../nix/README.md).
NixOS is the only supported system for now.

Keybinds to start with: `Super`+`/` lists all keybinds, `Super`+`Enter` opens a terminal.

Your own niri settings go to `~/.config/niri/custom.kdl`, which updates do not overwrite.

## Setting up the screen translator

It uses Google Cloud with your own key. Google asks for a payment card even for free usage.

1. Create or select a project in the [Google Cloud Console](https://console.cloud.google.com/)
   and link a billing account to it.
2. Enable the [Cloud Vision API](https://console.cloud.google.com/marketplace/product/google/vision.googleapis.com)
   and the [Cloud Translation API](https://console.cloud.google.com/marketplace/product/google/translate.googleapis.com).
3. In **IAM & Admin** > **Service Accounts**, create an account with the
   **Service Usage Consumer** and **Cloud Translation API User** roles.
4. In that account's **Manage keys**, add a new JSON key. A file is downloaded.
5. Press `Super`+`Shift`+`T`, click the key button at the bottom and paste the contents of the file.

The key is stored in your keyring, so you can delete the file afterwards.

## Built with

| Software | Purpose |
| --- | --- |
| [niri](https://github.com/YaLTeR/niri) | Wayland compositor |
| [Quickshell](https://quickshell.outfoxxed.me/) | QtQuick toolkit the shell is written in |
| [matugen](https://github.com/InioX/matugen) | Material color generation |

## Screenshots

Taken from the original illogical-impulse; Owari keeps its look.

| AI, settings app | Some widgets |
|:---|:---------------|
| <img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/5d4e7d07-d0b4-4406-a4c9-ed7ba90e3fe4" /> | <img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/6a32395f-9437-4192-8faf-2951a9e84cbe" /> |
| Window management | wow look its orange |
| <img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/c51bed8b-3670-4d4c-9074-873be224fb8e" /> | <img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/98703a66-0743-439f-a721-cef7afa6ab95" /> |

## Credits

Owari is based on [illogical-impulse](https://github.com/end-4/dots-hyprland) by
[end-4](https://github.com/end-4), ported from Hyprland to niri. Huge thanks to the author:
Owari would not exist without that work.

Thanks from the original project:

- [@clsty](https://github.com/clsty) for the original install script and many other things
- [@midn8hustlr](https://github.com/midn8hustlr) for greatly improving the color generation system
- [@outfoxxed](https://github.com/outfoxxed/) for Quickshell and the support around it
- Quickshell: [Soramane](https://github.com/caelestia-dots/shell/), [FridayFaerie](https://github.com/FridayFaerie/quickshell), [nydragon](https://github.com/nydragon/nysh)
- AGS: [Aylur](https://github.com/Aylur/dotfiles/tree/ags-pre-ts), [kotontrion](https://github.com/kotontrion/dotfiles)
- EWW: [fufexan](https://github.com/fufexan/dotfiles)

The license is GPL-3.0, see [LICENSE](../LICENSE).
