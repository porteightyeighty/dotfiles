{ pkgs, lib }:
name: p:
let
  hex = c: lib.removePrefix "#" c;
  h = slot: hex p.${slot};
  scheme = if p.light or false then "light" else "dark";

  paletteCss = ''
    /* ${name} — GTK3 (waybar) and GTK4 (swayosd) both resolve this. */

    @define-color bg ${p.bg};
    @define-color bg-alt ${p.bg_alt};
    @define-color bg-over ${p.bg_over};
    @define-color fg ${p.fg};
    @define-color fg-dim ${p.fg_dim};
    @define-color fg-muted ${p.fg_muted};
    @define-color accent ${p.accent};
    @define-color accent-alt ${p.accent_alt};
    @define-color ok ${p.ok};
    @define-color warn ${p.warn};
    @define-color error ${p.error};
    @define-color line ${p.line};
    @define-color rose ${p.rose};
    @define-color pine ${p.pine};
  '';

  paletteLua = ''
    -- ${name}
    return {
        bg         = "${p.bg}",
        bg_alt     = "${p.bg_alt}",
        bg_over    = "${p.bg_over}",
        fg         = "${p.fg}",
        fg_dim     = "${p.fg_dim}",
        fg_muted   = "${p.fg_muted}",
        accent     = "${p.accent}",
        accent_alt = "${p.accent_alt}",
        ok         = "${p.ok}",
        warn       = "${p.warn}",
        error      = "${p.error}",
        line       = "${p.line}",
        rose       = "${p.rose}",
        pine       = "${p.pine}",
    }
  '';

  makoConf = ''
    # ${name}
    background-color=${p.bg}ee
    text-color=${p.fg}
    border-color=${p.accent}

    [urgency=low]
    border-color=${p.fg_muted}

    [urgency=critical]
    border-color=${p.error}
  '';

  fuzzelConf = ''
    # ${name}
    [colors]
    background=${h "bg"}f2
    text=${h "fg"}ff
    prompt=${h "accent"}ff
    placeholder=${h "fg_muted"}ff
    input=${h "fg"}ff
    match=${h "accent"}ff
    selection=${h "bg_over"}ff
    selection-text=${h "fg"}ff
    selection-match=${h "accent"}ff
    message=${h "fg_dim"}ff
    counter=${h "fg_muted"}ff
    border=${h "accent"}ff
  '';

  swaylockConf = ''
    # ${name} — merged onto swaylock.base by theme-set.
    color=${h "bg"}

    ring-color=${h "accent"}
    ring-ver-color=${h "ok"}
    ring-wrong-color=${h "error"}
    ring-clear-color=${h "warn"}

    inside-color=${h "bg"}cc
    inside-ver-color=${h "bg"}cc
    inside-wrong-color=${h "bg"}cc
    inside-clear-color=${h "bg"}cc

    key-hl-color=${h "ok"}
    bs-hl-color=${h "error"}
    separator-color=00000000

    text-color=${h "fg"}
    text-ver-color=${h "ok"}
    text-wrong-color=${h "error"}
    text-clear-color=${h "warn"}
  '' + lib.optionalString (p ? wallpaper) ''

    image=~/.config/theme/current/wallpaper
    scaling=fill
  '';

  btopTheme = ''
    # ${name}
    theme[main_bg]="${p.bg}"
    theme[main_fg]="${p.fg}"
    theme[title]="${p.fg}"
    theme[hi_fg]="${p.accent}"
    theme[selected_bg]="${p.bg_over}"
    theme[selected_fg]="${p.fg}"
    theme[inactive_fg]="${p.fg_muted}"
    theme[proc_misc]="${p.accent_alt}"
    theme[cpu_box]="${p.line}"
    theme[mem_box]="${p.line}"
    theme[net_box]="${p.line}"
    theme[proc_box]="${p.line}"
    theme[div_line]="${p.line}"
    theme[temp_start]="${p.ok}"
    theme[temp_mid]="${p.warn}"
    theme[temp_end]="${p.error}"
    theme[cpu_start]="${p.accent_alt}"
    theme[cpu_mid]="${p.accent}"
    theme[cpu_end]="${p.error}"
    theme[free_start]="${p.bg_over}"
    theme[free_mid]="${p.ok}"
    theme[free_end]="${p.ok}"
    theme[cached_start]="${p.bg_over}"
    theme[cached_mid]="${p.accent_alt}"
    theme[cached_end]="${p.accent}"
    theme[available_start]="${p.bg_over}"
    theme[available_mid]="${p.warn}"
    theme[available_end]="${p.warn}"
    theme[used_start]="${p.bg_over}"
    theme[used_mid]="${p.rose}"
    theme[used_end]="${p.error}"
    theme[download_start]="${p.bg_over}"
    theme[download_mid]="${p.ok}"
    theme[download_end]="${p.accent_alt}"
    theme[upload_start]="${p.bg_over}"
    theme[upload_mid]="${p.rose}"
    theme[upload_end]="${p.error}"
  '';

  footColors = section: c:
    let
      h = slot: hex c.${slot};
      foot = {
        regular0 = "bg_alt";
        ansi4 = "pine";
        ansi5 = "accent";
        ansi6 = "accent_alt";
      } // (c.foot or { });
      hf = attr: h foot.${attr};
    in
    ''

      [${section}]
      background=${h "bg"}
      foreground=${h "fg"}

      regular0=${hf "regular0"}
      regular1=${h "error"}
      regular2=${h "ok"}
      regular3=${h "warn"}
      regular4=${hf "ansi4"}
      regular5=${hf "ansi5"}
      regular6=${hf "ansi6"}
      regular7=${h "fg_dim"}

      bright0=${h "fg_muted"}
      bright1=${h "error"}
      bright2=${h "ok"}
      bright3=${h "warn"}
      bright4=${hf "ansi4"}
      bright5=${hf "ansi5"}
      bright6=${hf "ansi6"}
      bright7=${h "fg"}

      selection-background=${h "bg_over"}
      selection-foreground=${h "fg"}
      cursor=${h "bg"} ${h "accent"}
    '';

  # Both slots are filled so theme-set can flip open windows by signal; the one
  # this theme doesn't use holds its toggle counterpart.
  footIni = ''
    # ${name} — foot palette (included via ~/.config/theme/current/foot.ini).
    initial-color-theme=${scheme}
  ''
  + footColors "colors-dark" (if scheme == "dark" then p else import ./rose-pine/palette.nix)
  + footColors "colors-light" (if scheme == "light" then p else import ./rose-pine-dawn/palette.nix);

  background = "${p.bg}\n";

  files = {
    "palette.css" = paletteCss;
    "palette.lua" = paletteLua;
    "mako.conf" = makoConf;
    "fuzzel.conf" = fuzzelConf;
    "swaylock.conf" = swaylockConf;
    "btop.theme" = btopTheme;
    "foot.ini" = footIni;
    "background" = background;
    "scheme" = "${scheme}\n";
  };
in
pkgs.runCommand "theme-${name}" { } ''
  mkdir -p $out
  ${lib.concatStringsSep "\n" (
    lib.mapAttrsToList (fname: content: ''
      cp ${pkgs.writeText fname content} $out/${lib.escapeShellArg fname}
    '') files
  )}
  ${lib.optionalString (p ? wallpaper) ''
    cp ${p.wallpaper} $out/wallpaper
  ''}
''
