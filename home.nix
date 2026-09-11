{ pkgs, config, lib, ... }:

let
  # The dotfiles working tree. Configs are symlinked back here (out-of-store) so
  # live edits take effect without a home-manager rebuild.
  dotfiles = "${config.home.homeDirectory}/dotfiles";
  link = path: config.lib.file.mkOutOfStoreSymlink "${dotfiles}/${path}";
in
{
  # home.username + home.homeDirectory are injected per-account by flake.nix.
  home.stateVersion = "25.05";

  programs.home-manager.enable = true;

  # The options docs build (nixosOptionsDoc) warns about an uncontexted store
  # path on every switch. Cost: no `man home-configuration.nix`.
  manual.manpages.enable = false;

  # The unread-news notice never clears (bare `home-manager news` can't find a
  # flake config), so it just accumulates. Read it with:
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
    python3

    nodejs_24
    prettier

    # Zig version manager. zvm itself is nix-managed; the Zig toolchains it
    # installs land in ~/.zvm (see sessionPath below).
    zvm

    # Rust toolchain (stable, from nixpkgs). rust-analyzer is installed via
    # Mason; RUST_SRC_PATH below points it at the std library source.
    rustc
    cargo
    clippy
    rustfmt

    # Apex lint
    pmd

    # Yazi preview deps
    poppler-utils # PDF
    ffmpeg-full   # video thumbnails
    resvg         # SVG
    _7zz          # archive preview (7zz)
    imagemagick   # broad image formats (HEIC etc.)

    # Fonts
    nerd-fonts.monaspace
  ]
  # ── Hyprland desktop (Linux only) ─────────────────────────────────────────
  # Fedora retired the `hyprland` compositor package after F42 and the
  # solopasha COPR only builds for rawhide, so nixpkgs is the source here.
  #
  # Deliberately minimal: the compositor plus only what the config's keybinds
  # actually invoke. A wallpaper daemon, clipboard history and theming are all
  # one line each — add them when you want them rather than inheriting someone
  # else's desktop.
  ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [
    hyprland
    fuzzel         # $menu — SUPER+R
    brightnessctl  # XF86MonBrightness binds
    playerctl      # XF86Audio{Next,Prev,Play} binds
    # wpctl (volume binds) comes from Fedora's wireplumber, not nix.

    waybar         # status bar, autostarted from hyprland.lua
    mako           # notification daemon, D-Bus activated
    libnotify      # notify-send, for testing mako

    grim           # screenshot capture — Print
    slurp          # region picker, feeds grim on Print
    wl-clipboard   # wl-copy, the second half of the screenshot pipe

    hypridle       # idle ladder: dim, lock, DPMS off, suspend
    hyprpolkitagent # privilege prompts — see the autostart note in hyprland.lua
    # The locker itself (swaylock) is a dnf package, not a nix one — pam_unix
    # needs the setuid-root unix_chkpwd helper and the store cannot carry
    # setuid. See scripts/fedora-bootstrap.sh.
  ];

  # rust-analyzer (installed via Mason) needs the std library source to provide
  # completion/hover for std. nixpkgs ships it as a separate path.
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

  # Native module: git. Identity is deliberately kept OUT of the repo: each
  # account supplies its own untracked ~/.config/git/config.local with a [user]
  # block. Everything shared (excludes, etc.) lives here.
  programs.git = {
    enable = true;
    settings.core.excludesFile = "${config.home.homeDirectory}/.gitignore_global";
    includes = [ { path = "${config.home.homeDirectory}/.config/git/config.local"; } ];
  };

  # Native module: tmux (replaces tpm + dot-tmux.conf)
  programs.tmux = {
    enable = true;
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
    # Required for image.nvim's kitty graphics protocol to pass through tmux
    # to Ghostty (inline Jupyter/molten plots).
    extraConfig = ''
      set -gq allow-passthrough on
      set -g renumber-windows on
      set -g visual-activity off
      set -g mode-keys vi
      # Active pane marked by a title bar tmux draws itself, so apps that paint
      # their own background (lazygit, delta) can't wash the highlight out.
      # Colours are Dracula's, matching the Ghostty theme.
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
      ExecStart = "${config.programs.tmux.package}/bin/tmux start-server";
      ExecStop = "${config.programs.tmux.package}/bin/tmux kill-server";
      RemainAfterExit = true;
    };
  };

  # Native module: starship. home-manager renders these settings to
  # ~/.config/starship.toml. `\$` escapes a literal `$` for nix; `\${count}`
  # passes a literal `${count}` through to starship's own templating.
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

      # Warn when this isn't a top-level shell (nix shell, manual subshells, …).
      # `nix shell` spawns a child shell so SHLVL increments; it sets no marker
      # env var, so SHLVL is the honest signal. threshold is "show at this depth
      # or deeper" — tune to (baseline SHLVL of a normal terminal + 1).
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

  # Native module: zsh. home-manager installs zsh from nixpkgs and generates
  # ~/.zshrc; we keep the live-edit workflow by having that generated file
  # `source` the working-tree dot-zshrc (read at shell startup, so edits take
  # effect immediately without a rebuild).
  programs.zsh = {
    enable = true;
    enableCompletion = false;
    initContent = "source ${dotfiles}/dot-zshrc";
  };

  # Login shell. Standalone home-manager can't manage /etc/passwd declaratively,
  # so this activation script does it at switch time: allowlist the binary in
  # /etc/shells (needs sudo) then chsh. Fully idempotent — a no-op once the login
  # shell already matches.
  #
  # On Linux it prefers a zsh the OS already ships, falling back to the nix one
  # only when there isn't one.
  #
  # Why not just always use the nix zsh: on SELinux distros (Fedora) /usr/bin/login
  # runs in the local_login_t domain, which may only exec files labelled
  # shell_exec_t. Everything under /nix/store is default_t, so a nix-store login
  # shell makes every TTY login bounce — the password is accepted, then the exec
  # is denied and the session closes in the same second. Graphical logins run
  # unconfined and are unaffected, which is why this stays invisible until the
  # first ctrl+alt+F3.
  #
  # Nothing is lost by using the system binary: home-manager still owns
  # .zshrc/.zshenv and sources every plugin out of the store, so the environment
  # is identical either way.
  home.activation.setDefaultShell =
    lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      # Home Manager's activation PATH holds only nix store paths (coreutils etc.),
      # not /usr/bin — so reference system tools by absolute path and parse dscl's
      # output with the shell instead of awk.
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
        CURRENT="$(getent passwd "$USER" 2>/dev/null | cut -d: -f7)"
        chsh=chsh
        sudo=sudo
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

  # Non-NixOS Linux: put the nix profile's share/ ahead of the system dirs in
  # XDG_DATA_DIRS. Without this the desktop entries and D-Bus service files for
  # nix-installed apps (notably the portal below) are invisible to the session.
  targets.genericLinux.enable = lib.mkIf pkgs.stdenv.hostPlatform.isLinux true;

  # Generate a fontconfig that includes nix-installed fonts (nerd-fonts.monaspace),
  # so GUI apps can resolve them by name. Nothing needs it yet — it matters as
  # soon as a bar / launcher / lock screen is added.
  fonts.fontconfig.enable = true;

  # Portals: screenshare, file pickers, xdg-open. Taken from nix rather than
  # Fedora so the hyprland backend matches the compositor version — Fedora's
  # xdg-desktop-portal-hyprland is still built against the 0.4x series.
  xdg.portal = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
    enable = true;
    extraPortals = with pkgs; [
      xdg-desktop-portal-hyprland
      xdg-desktop-portal-gtk
    ];
    config.hyprland.default = [ "hyprland" "gtk" ];
    xdgOpenUsePortal = true;
  };

  # Symlinked configs -> point at the working tree (live edits, no rebuild)
  home.file.".local/bin/starship-sf-org".source = link "dot-local/bin/starship-sf-org";
  home.file.".local/bin/hyprland-session" = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
    source = link "dot-local/bin/hyprland-session";
  };
  home.file.".gitignore_global".source = link "dot-gitignore_global";
  home.file.".npmrc".source = link "dot-npmrc";

  xdg.configFile."nvim".source = link "dot-config/nvim";
  xdg.configFile."ghostty".source = link "dot-config/ghostty";
  xdg.configFile."yazi".source = link "dot-config/yazi";

  xdg.configFile."hypr" = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
    source = link "dot-config/hypr";
  };
  xdg.configFile."waybar" = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
    source = link "dot-config/waybar";
  };
  xdg.configFile."mako" = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
    source = link "dot-config/mako";
  };
  # swaylock itself comes from dnf, but its config is ours to manage.
  xdg.configFile."swaylock" = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
    source = link "dot-config/swaylock";
  };
}
