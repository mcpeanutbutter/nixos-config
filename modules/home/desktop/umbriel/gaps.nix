{
  flake.modules.homeManager.base.imports = [
    (
      { pkgs, ... }:
      {
        # Umbriel twin of niri-cycle-gaps (modules/home/desktop/niri/enable.nix):
        # tight -> medium -> loose. Umbriel takes runtime overrides over IPC, so
        # tight/loose set the gap and struts in memory, and medium drops the
        # overrides to fall back to config.toml (gap 16, struts 24/24/0/24).
        # Overrides last until the compositor exits, like the state file.
        home.packages = [
          (pkgs.writeShellScriptBin "umbriel-cycle-gaps" ''
            state_file="''${XDG_RUNTIME_DIR:-/tmp}/umbriel-gap-preset"
            current=$(cat "$state_file" 2>/dev/null || echo medium)
            case "$current" in
              tight)  next=medium ;;
              medium) next=loose  ;;
              *)      next=tight  ;;
            esac

            keys="layout.gap layout.struts.left layout.struts.right layout.struts.top layout.struts.bottom"
            set_all() {
              umbriel config set layout.gap "$1"
              umbriel config set layout.struts.left "$2"
              umbriel config set layout.struts.right "$3"
              umbriel config set layout.struts.top "$4"
              umbriel config set layout.struts.bottom "$5"
            }
            case "$next" in
              tight) set_all 4 0 0 0 0 ;;
              loose) set_all 24 48 48 16 32 ;;
              medium) for k in $keys; do umbriel config unset "$k"; done ;;
            esac

            echo "$next" > "$state_file"
            if command -v noctalia-cycle-gaps >/dev/null 2>&1; then
              noctalia-cycle-gaps "$next"
            fi
          '')
        ];
      }
    )
  ];
}
