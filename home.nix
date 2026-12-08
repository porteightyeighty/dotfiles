{ pkgs, config, lib, ... }:

let
  # Configs symlink back to the working tree (out-of-store), so edits are live.
  dotfiles = "${config.home.homeDirectory}/dotfiles";
  link = path: config.lib.file.mkOutOfStoreSymlink "${dotfiles}/${path}";
  themes = import ./dot-config/themes { inherit pkgs lib; };

  # A headless server (DOTFILES_HEADLESS=1 in its untracked shell env) skips
  # the whole Hyprland desktop stack; unset keeps the normal desktop default.
  isDesktop = pkgs.stdenv.hostPlatform.isLinux && builtins.getEnv "DOTFILES_HEADLESS" == "";
in
lib.mkMerge [
{
  # home.username + home.homeDirectory are injected per-account by flake.nix.
  home.stateVersion = "25.05";

  programs.home-manager.enable = true;

  # Per-project shells via .envrc + flakes
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  # nixosOptionsDoc warns about an uncontexted store path on every switch.
  # Cost: no `man home-configuration.nix`.
  manual.manpages.enable = false;

  # The unread-news notice never clears (bare `home-manager news` can't find a
  # flake config). Read it with:
  #   home-manager news --flake ~/dotfiles#default --impure
  news.display = "silent";

  home.packages = with pkgs; [
    # Shell / UX
    ripgrep
    fd
    fzf
    zoxide
    yazi
    jq
    tree
    tldr
    wget
    openssl
    curl
    cacert
    bat
    jless
    btop

    # Git / dev
    lazygit
    gh
    universal-ctags
    neovim
    tree-sitter
    nixd
    python3

    nodejs_24
    prettier

    # Zig version manager; its toolchains land in ~/.zvm (see sessionPath).
    zvm

    # Rust toolchain. rust-analyzer comes from Mason; RUST_SRC_PATH below
    # points it at the std source.
    rustc
    cargo
    clippy
    rustfmt

    # Apex lint
    pmd
  ]
  # ── Hyprland desktop (Linux only) ─────────────────────────────────────────
  # From nixpkgs: Fedora retired the compositor package after F42. Deliberately
  # minimal — only what the config's keybinds actually invoke.
  ++ lib.optionals isDesktop [
    hyprland
    foot           # Wayland terminal — SUPER+Q, fuzzel, picker. macOS keeps ghostty.
    fuzzel         # $menu — SUPER+SPACE
    brightnessctl  # XF86MonBrightness binds
    playerctl      # XF86Audio{Next,Prev,Play} binds
    swayosd        # on-screen volume/brightness indicator for the XF86 binds
    # wpctl is no longer bound to a key — swayosd drives WirePlumber directly.

    waybar         # status bar, autostarted from hypr/modules/autostart.lua
    mako           # notification daemon, D-Bus activated
    libnotify      # notify-send, for testing mako
    swaybg         # wallpaper, autostarted from hypr/modules/autostart.lua

    grim           # screenshot capture — Print
    slurp          # region picker, feeds grim on Print
    wl-clipboard   # wl-copy, the second half of the screenshot pipe
    cliphist       # clipboard history — SUPER+SHIFT+V

    hypridle       # idle ladder: dim, lock, DPMS off, suspend
    hyprshutdown   # graceful session exit — SUPER+M prefers it over dsp.exit()

    wifitui            # NM wifi picker TUI — SUPER+CTRL+W, waybar network module
    bluetui            # Bluetooth picker TUI — SUPER+CTRL+B, waybar bluetooth module
    wiremix            # PipeWire mixer TUI — settings menu, via `picker`
    udiskie            # auto-mount removable drives (udisks2 daemon) — autostart.lua
    smartmontools      # smartctl — drive health
    # Partition/format via util-linux (cfdisk, mkfs, lsblk) — base on Arch, dnf on Fedora.
    # swaylock and mate-polkit come from dnf, not nix — both need a setuid PAM
    # helper. See scripts/fedora-bootstrap.sh.

    cliamp         # TUI music player — yazi audio opener

    # Yazi preview deps — image/video rendering is desktop-only.
    poppler-utils # PDF
    ffmpeg-full   # video thumbnails
    resvg         # SVG
    _7zz          # archive preview (7zz)
    imagemagick   # broad image formats (HEIC etc.)

    # Fonts
    nerd-fonts.monaspace
    nerd-fonts.symbols-only # icon fallback for waybar — text stays Inter
    inter          # proportional UI font — fuzzel
  ];

  home.sessionVariables.RUST_SRC_PATH = "${pkgs.rustPlatform.rustLibSrc}";

  home.sessionPath = [
    "${config.home.homeDirectory}/.npm-global/bin"
    "${config.home.homeDirectory}/.zvm/bin" # zvm's active zig toolchain
  ];

  # nix's OpenSSL curl/git ignore the macOS keychain, so they reject TLS-
  # intercepting AV/proxies (e.g. Bitdefender) whose CA only lives there.
  # Build a bundle = nixpkgs roots + whatever the OS trusts, and point OpenSSL
  # at it. The keychain dump auto-captures any per-machine MITM CA, so it's
  # portable across machines.
  home.sessionVariables.SSL_CERT_FILE = "${config.xdg.dataHome}/ca-certificates/bundle.crt";
  home.sessionVariables.NIX_SSL_CERT_FILE = "${config.xdg.dataHome}/ca-certificates/bundle.crt";

  home.activation.buildCaBundle =
    lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      OUT="${config.xdg.dataHome}/ca-certificates/bundle.crt"
      $DRY_RUN_CMD mkdir -p "$(dirname "$OUT")"
      cat "${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt" > "$OUT"
      if [ "$(uname)" = "Darwin" ]; then
        for kc in /Library/Keychains/System.keychain \
                  /System/Library/Keychains/SystemRootCertificates.keychain \
                  "$HOME/Library/Keychains/login.keychain-db"; do
          /usr/bin/security find-certificate -a -p "$kc" 2>/dev/null >> "$OUT" || true
        done
      fi
    '';

  # Identity is kept out of the repo — each account supplies its own untracked
  # ~/.config/git/config.local with a [user] block.
  programs.git = {
    enable = true;
    settings.core.excludesFile = "${config.home.homeDirectory}/.gitignore_global";
    includes = [ { path = "${config.home.homeDirectory}/.config/git/config.local"; } ];
  };

  programs.tmux = {
    enable = true;
    # tmux-256color carries the extended caps (Smulx/Setulc/RGB) that foot
    # supports; the built-in screen-256color default lacks them.
    terminal = "tmux-256color";
    prefix = "C-b";
    plugins = with pkgs.tmuxPlugins; [
      sensible
      vim-tmux-navigator
      extrakto
      {
        plugin = resurrect;
        # nvim is in resurrect's default list; these are additive.
        extraConfig = ''
          set -g @resurrect-processes 'lazygit yazi'
        '';
      }
      {
        plugin = continuum;
        extraConfig = ''
          set -g @continuum-restore 'on'
          set -g @continuum-save-interval '10'
        '';
      }
      {
        plugin = dracula;
        extraConfig = ''
          set -g @dracula-show-powerline true
          set -g @dracula-plugins "battery weather"
          set -g @dracula-show-fahrenheit false
        '';
      }
    ];
    # allow-passthrough: graphics (yazi sixel) through tmux to the terminal.
    extraConfig = ''
      set -gq allow-passthrough on
      set -g renumber-windows on
      set -g visual-activity off
      set -g mode-keys vi
      # Active pane marked by a tmux-drawn title bar, so apps painting their own
      # background (lazygit, delta) can't wash the highlight out.
      set -g pane-border-lines heavy
      setw -g pane-border-indicators off
      set -g pane-border-status top
      set -g pane-border-format '#[align=left] #P '
      set -g pane-border-style 'fg=colour61'
      set -g pane-active-border-style 'fg=black,bg=colour84,bold'
    '';
  };

  # Headless tmux server at login so continuum restores. Replaces
  # @continuum-boot, which opens Terminal.app and leaves it open.
  launchd.agents.tmux-restore = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
    enable = true;
    config = {
      ProgramArguments = [ "${config.programs.tmux.package}/bin/tmux" "start-server" ];
      RunAtLoad = true;
    };
  };

  # Linux equivalent of the launchd agent above: headless tmux server at login
  # so continuum restores without opening a terminal.
  systemd.user.services.tmux-restore = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
    Unit.Description = "Headless tmux server (continuum restore)";
    Install.WantedBy = [ "default.target" ];
    Service = {
      Type = "forking";
      # Without this the server inherits the login session's cwd; if that dir
      # is later deleted every pane it spawns has a dead cwd ("shell-init:
      # error retrieving current directory").
      WorkingDirectory = "%h";
      ExecStart = "${config.programs.tmux.package}/bin/tmux start-server";
      ExecStop = "${config.programs.tmux.package}/bin/tmux kill-server";
      RemainAfterExit = true;
    };
  };

  # `\$` escapes a literal `$` for nix; `\${count}` passes `${count}` through
  # to starship's templating.
  programs.starship = {
    enable = true;
    settings = {
      right_format = "$time";
      command_timeout = 5000;

      format = ''
        [┌─](bold bright-black) $directory$git_branch$git_status$nix_shell$shlvl$nodejs$python$java$lua$rust$package$cmd_duration$custom$status
        [└─](bold bright-black)$character'';

      directory = {
        truncation_length = 3;
        truncate_to_repo = true;
        style = "cyan";
        repo_root_style = "bold purple";
        read_only = " ";
        repo_root_format = "[$before_root_path]($before_repo_root_style)[$repo_root]($repo_root_style)[$path]($style)[$read_only]($read_only_style) ";
      };

      git_status = {
        staged = "+\${count}";
        modified = "!\${count}";
        deleted = "✘\${count}";
        renamed = "»\${count}";
        untracked = "?\${count}";
        conflicted = "=\${count}";
        stashed = "\\\$\${count}";
        ahead = "⇡\${count}";
        behind = "⇣\${count}";
        diverged = "⇡\${ahead_count}⇣\${behind_count}";
      };

      # Warn when this isn't a top-level shell (nix shell, subshells). threshold
      # is "show at this depth or deeper": normal terminal SHLVL + 1.
      shlvl = {
        disabled = false;
        threshold = 2;
        symbol = "↕ ";
        style = "bold yellow";
        format = "[$symbol$shlvl]($style) ";
      };

      cmd_duration = {
        min_time = 200;
        format = "took [$duration](bold yellow) ";
      };

      time = {
        disabled = false;
        style = "bold bright-black";
        format = "[$time]($style)";
      };

      status = {
        disabled = false;
        symbol = "✗";
        style = "bold red";
        format = "[\\[$symbol$status_common_meaning$status_signal_name$status_maybe_int\\]]($style) ";
        map_symbol = true;
      };

      character = {
        success_symbol = "[➤](bold green)";
        error_symbol = "[➤](bold red)";
      };

      custom.sf = {
        description = "Salesforce target org";
        detect_files = [ "sfdx-project.json" ];
        symbol = "☁ ";
        style = "bold bright-blue";
        command = "starship-sf-org";
        format = "using [$symbol$output ](bright-blue)";
      };
    };
  };

  # The generated ~/.zshrc sources the working-tree dot-zshrc, so edits are live.
  programs.zsh = {
    enable = true;
    enableCompletion = false;
    initContent = "source ${dotfiles}/dot-zshrc";
  };

  # Login shell: standalone home-manager can't manage /etc/passwd, so allowlist
  # the binary in /etc/shells (sudo) then chsh at switch time. Idempotent.
  #
  # Linux prefers a system zsh: under SELinux /usr/bin/login may only exec
  # shell_exec_t, and /nix/store is default_t, so a store login shell makes every
  # TTY login bounce. Graphical logins are unconfined, so this hides until the
  # first ctrl+alt+F3. home-manager still owns .zshrc, so nothing is lost.
  home.activation.setDefaultShell =
    lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      # The activation PATH holds only store paths, so reference system tools
      # absolutely and parse dscl's output with the shell rather than awk.
      if [ "$(uname)" = "Darwin" ]; then
        # macOS has no SELinux and ships an ancient /bin/zsh, so keep the nix one.
        ZSH="${config.programs.zsh.package}/bin/zsh"
        CURRENT="$(/usr/bin/dscl . -read "/Users/$USER" UserShell 2>/dev/null)"
        CURRENT="''${CURRENT#UserShell: }"
        chsh=/usr/bin/chsh
        sudo=/usr/bin/sudo
      else
        ZSH=""
        for candidate in /usr/bin/zsh /bin/zsh; do
          [ -x "$candidate" ] && { ZSH="$candidate"; break; }
        done
        [ -n "$ZSH" ] || ZSH="${config.programs.zsh.package}/bin/zsh"
        CURRENT="$(/usr/bin/getent passwd "$USER" 2>/dev/null | cut -d: -f7)"
        chsh=/usr/bin/chsh
        sudo=/usr/bin/sudo
      fi
      if [ "$CURRENT" != "$ZSH" ]; then
        if ! ${pkgs.gnugrep}/bin/grep -qxF "$ZSH" /etc/shells; then
          echo "Adding $ZSH to /etc/shells (sudo)…"
          echo "$ZSH" | "$sudo" tee -a /etc/shells >/dev/null
        fi
        echo "Setting login shell to $ZSH (chsh)…"
        "$chsh" -s "$ZSH" || echo "chsh failed — run: $chsh -s $ZSH"
      fi
    '';

  # Non-NixOS: put the nix profile's share/ ahead of the system XDG_DATA_DIRS,
  # or desktop entries and D-Bus service files (e.g. the portal) are invisible.
  targets.genericLinux.enable = lib.mkIf isDesktop true;

  # fontconfig covering nix-installed fonts, so GUI apps resolve them by name.
  fonts.fontconfig.enable = lib.mkIf isDesktop true;

  # GTK apps (portal file dialogs, nautilus) and swayosd, which has no colours
  # of its own beyond style.css and otherwise renders light against everything
  # else. No Tokyo Night GTK theme exists any more — both nixpkgs ports were
  # removed with gtk-engine-murrine — so adw-gtk3-dark plus prefer-dark.
  gtk = lib.mkIf isDesktop {
    enable = true;

    # libadwaita (GTK4) follows color-scheme and ignores prefer-dark.
    colorScheme = "dark";

    theme       = { name = "adw-gtk3-dark";            package = pkgs.adw-gtk3; };
    iconTheme   = { name = "Papirus-Dark";             package = pkgs.papirus-icon-theme; };
    cursorTheme = { name = "Bibata-Modern-Classic";    package = pkgs.bibata-cursors; size = 24; };

    # settings.ini, so this works without dconf.
    gtk3.extraConfig.gtk-application-prefer-dark-theme = 1;
    gtk4.extraConfig.gtk-application-prefer-dark-theme = 1;

    # home-manager writes the enum's ordinal (2); GTK's settings.ini parser
    # wants the nick, and warns on every GTK4 app start otherwise.
    gtk4.extraConfig.gtk-interface-color-scheme = "dark";

    # Defaults to null upstream now; adw-gtk3 does ship gtk-4.0 assets, so keep
    # GTK4 pointed at it deliberately rather than by deprecated default.
    gtk4.theme = { name = "adw-gtk3-dark"; package = pkgs.adw-gtk3; };
  };

  # Portals: screenshare, file pickers, xdg-open. From nix so the hyprland
  # backend matches the compositor — Fedora's is built against the 0.4x series.
  xdg.portal = lib.mkIf isDesktop {
    enable = true;
    extraPortals = with pkgs; [
      xdg-desktop-portal-hyprland
      xdg-desktop-portal-gtk
    ];
    config.hyprland.default = [ "hyprland" "gtk" ];
    xdgOpenUsePortal = true;
  };

  # GNOME Control Center quits unless XDG_CURRENT_DESKTOP names GNOME (or
  # Unity). fuzzel ignores OnlyShowIn by default, so the stock entry is listed
  # but launch-aborts. This override shadows it (hiPrio, and the nix profile's
  # share/ leads XDG_DATA_DIRS) without OnlyShowIn, and fakes the variable for
  # just that one process — never session-wide, since Hyprland and the portals
  # key off XDG_CURRENT_DESKTOP themselves.
  xdg.desktopEntries."org.gnome.Settings" = lib.mkIf isDesktop {
    name = "GNOME Settings";
    exec = "env XDG_CURRENT_DESKTOP=GNOME gnome-control-center";
    icon = "org.gnome.Settings";
    categories = [ "GNOME" "GTK" "Settings" ];
  };

  # The `settings` picker (SUPER+comma) as a launcher entry too. GNOME's is
  # renamed above since fuzzel lists raw Name values and two "Settings" would
  # be indistinguishable.
  xdg.desktopEntries."settings-menu" = lib.mkIf isDesktop {
    name = "Settings";
    exec = "settings";
    icon = "preferences-system";
    categories = [ "Settings" "System" ];
  };

  # Previous generations linked ~/.config/themes as an out-of-store directory.
  # Per-theme store links would write through that symlink into the repo.
  home.activation.unlinkRepoThemes = lib.mkIf isDesktop (
    lib.hm.dag.entryBefore [ "checkLinkTargets" ] ''
      if [ -L "$HOME/.config/themes" ]; then
        run rm -f "$HOME/.config/themes"
      fi
    ''
  );

  # A fresh machine has no ~/.config/theme/current, and mako, fuzzel and waybar
  # all fail to parse without it. Only fires when absent, so it never fights a
  # theme chosen with theme-set.
  home.activation.defaultTheme = lib.mkIf isDesktop (
    lib.hm.dag.entryAfter [ "linkGeneration" ] ''
      if [ ! -e "$HOME/.config/theme/current" ]; then
        run "$HOME/.local/bin/theme-set" rose-pine || true
      fi
    ''
  );

  # Symlinked configs -> point at the working tree (live edits, no rebuild)
  home.file.".local/bin/starship-sf-org".source = link "dot-local/bin/starship-sf-org";
  home.file.".local/bin/hyprland-session" = lib.mkIf isDesktop {
    source = link "dot-local/bin/hyprland-session";
  };
  home.file.".local/bin/theme-set" = lib.mkIf isDesktop {
    source = link "dot-local/bin/theme-set";
  };
  home.file.".local/bin/hypr-bindings" = lib.mkIf isDesktop {
    source = link "dot-local/bin/hypr-bindings";
  };
  home.file.".local/bin/picker" = lib.mkIf isDesktop {
    source = link "dot-local/bin/picker";
  };
  home.file.".local/bin/settings" = lib.mkIf isDesktop {
    source = link "dot-local/bin/settings";
  };
  home.file.".local/bin/wifi-login" = lib.mkIf isDesktop {
    source = link "dot-local/bin/wifi-login";
  };
  home.file.".local/bin/dialogue-boost" = lib.mkIf isDesktop {
    source = link "dot-local/bin/dialogue-boost";
  };
  home.file.".gitignore_global".source = link "dot-gitignore_global";
  home.file.".npmrc".source = link "dot-npmrc";

  xdg.configFile."nvim".source = link "dot-config/nvim";
  xdg.configFile."yazi".source = link "dot-config/yazi";

  # Terminal is platform-gated: foot on Linux/Wayland, ghostty on macOS. The
  # ghostty config carries macOS-only options (macos-option-as-alt), so it is
  # not linked on Linux.
  xdg.configFile."foot" = lib.mkIf isDesktop {
    source = link "dot-config/foot";
  };
  xdg.configFile."ghostty" = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
    source = link "dot-config/ghostty";
  };

  xdg.configFile."hypr" = lib.mkIf isDesktop {
    source = link "dot-config/hypr";
  };
  xdg.configFile."waybar" = lib.mkIf isDesktop {
    source = link "dot-config/waybar";
  };
  xdg.configFile."mako" = lib.mkIf isDesktop {
    source = link "dot-config/mako";
  };
  # Only the base file — theme-set writes ~/.config/swaylock/config alongside it,
  # so this one cannot be a whole-directory symlink into the repo.
  xdg.configFile."swaylock/swaylock.base" = lib.mkIf isDesktop {
    source = link "dot-config/swaylock/swaylock.base";
  };
  xdg.configFile."swayosd" = lib.mkIf isDesktop {
    source = link "dot-config/swayosd";
  };
  xdg.configFile."fuzzel" = lib.mkIf isDesktop {
    source = link "dot-config/fuzzel";
  };
  xdg.configFile."pipewire" = lib.mkIf isDesktop {
    source = link "dot-config/pipewire";
  };
  # opencode is installed on both OSes, so this is not platform-gated.
  xdg.configFile."opencode" = {
    source = link "dot-config/opencode";
  };
}
(lib.mkIf isDesktop {
  # Generated at build time from dot-config/themes/<name>/palette.nix.
  # Switching stays rebuild-free via theme-set.
  xdg.configFile = lib.mapAttrs' (name: drv:
    lib.nameValuePair "themes/${name}" { source = drv; }
  ) themes // {
    "theme/palette.fallback.lua".source = "${themes.rose-pine}/palette.lua";
  };
})
]
