# NixOS Configuration

A modular NixOS configuration managed through Nix Flakes. Currently configured for three machines — `amateria` (Framework 16 laptop), `selenitic` (ThinkPad T480s), and `spire` (AMD desktop). The repository uses a clean separation between host-specific, user-specific, and reusable module layers.

## Hosts

| Host        | Machine               | CPU              | GPU               | nixos-hardware modules                                                                                         |
| ----------- | --------------------- | ---------------- | ----------------- | -------------------------------------------------------------------------------------------------------------- |
| `amateria`  | Framework Laptop 16   | AMD Ryzen 7840HS | AMD Radeon (iGPU) | `framework-16-7040-amd` (fwupd, fprintd, SSD TRIM, AMD iGPU KMS, touchpad, bluetooth)                          |
| `selenitic` | Lenovo ThinkPad T480s | Intel i7-8650U   | Intel UHD 620     | `lenovo-thinkpad-t480s` (throttled, SSD TRIM, Intel microcode, ThinkPad common)                                |
| `spire`     | ASRock B550 desktop   | AMD Ryzen 5900X  | AMD RX 9070 XT    | `common-cpu-amd` + `common-gpu-amd` + `common-pc-ssd` (AMD microcode, GPU early KMS, 32-bit support, SSD TRIM) |

## Directory Structure

```
├── flake.nix                    # Flake definition: inputs, host configs, mkNixosConfiguration
├── flake.lock                   # Locked input versions
├── users/<username>/            # User identity (name, password, ssh/git settings)
├── hosts/<hostname>/            # NixOS config per host (imports + hardware)
│   ├── default.nix
│   └── hardware-configuration.nix
├── home/<username>/<hostname>/  # Home Manager config per user+host
│   └── default.nix
├── modules/
│   ├── nixos/                   # Reusable NixOS modules (system-level)
│   │   ├── common/              # Bootloader, kernel, networking, audio, users, locale
│   │   ├── desktop/             # Desktop environment (niri/)
│   │   ├── programs/            # System programs (docker/)
│   │   └── services/            # System services (stylix/, sops/, bitdefender/, clamav/, glpi-agent/)
│   └── home-manager/            # Reusable Home Manager modules (user-level)
│       ├── common/              # Shared packages, programs, session config
│       ├── desktop/             # Desktop user config (niri/, waybar/, mako/, swww/)
│       └── programs/            # Per-program config (git/, zsh/, nixvim/, sops/, etc.)
├── overlays/                    # Package overlays (stable packages, custom versions)
└── secrets/                     # Sops-encrypted secrets (git emails, SSH config)
```

## Adding a New Host

This guide walks through adding a new machine to this configuration. Most of the work happens on an **existing machine** where the repo already lives — only hardware discovery and key placement require the new machine.

> **Why sops matters**: every host decrypts its secrets (git identities, work SSH config, service tokens) at activation with its own **post-quantum host key** at `/var/lib/sops-nix/key.txt`, via NixOS sops-nix. Until that key is listed in `.sops.yaml` and the secret files are re-encrypted for it, activation can't decrypt them and the git/ssh includes are missing. The **user age key** is only needed to edit secrets (including adding a new host's key).

### Phase 1: Create the host configuration `[existing machine]`

All config files can be written on any machine where the repo already lives.

1. **Add the host entry to `flake.nix`** in the `hosts` object:

   ```nix
   hosts = {
     # ... existing hosts ...
     <hostname> = {
       system = "x86_64-linux";
       theme = "material-darker";
       stateVersion = "25.11";          # Match the NixOS release you'll install
       desktopEnvironment = "niri";
       thermalZone = null;              # Optional — can be set after first boot
      hwmon = null;                    # Optional — alternative to thermalZone for AMD systems
     };
   };
   ```

2. **Register in `nixosConfigurations`** (also in `flake.nix`):

   ```nix
   nixosConfigurations = {
     # ... existing hosts ...
     <hostname> = mkNixosConfiguration "<hostname>" "jonas";
   };
   ```

3. **Create `hosts/<hostname>/default.nix`** — copy from an existing host like `amateria` and adjust. Leave `hardware-configuration.nix` absent for now (generated in Phase 2):

   ```nix
   {
     hostname,
     nixosModules,
     hostConfig,
     ...
   }:
   {
     imports = [
       ./hardware-configuration.nix
       "${nixosModules}/common"
       "${nixosModules}/desktop/${hostConfig.desktopEnvironment}"
       "${nixosModules}/programs/docker"
       "${nixosModules}/services/stylix"
       # "${nixosModules}/services/sops"        # Only if using NixOS-level secrets (see Phase 3)
       # "${nixosModules}/services/bitdefender"  # Optional, requires services/sops
       # "${nixosModules}/services/clamav"       # Optional
     ];

     networking.hostName = hostname;

     system.stateVersion = hostConfig.stateVersion;
   }
   ```

4. **Create `home/jonas/<hostname>/default.nix`** — copy from an existing host. Monitor config is a placeholder until first boot:

   ```nix
   {
     lib,
     nhModules,
     hostConfig,
     ...
   }:
   {
     imports =
       [
         "${nhModules}/common"
       ]
       ++ lib.optionals (hostConfig.desktopEnvironment == "niri") [
         "${nhModules}/desktop/niri"
         "${nhModules}/desktop/waybar"
         "${nhModules}/desktop/mako"
         "${nhModules}/desktop/swww"
       ];

     # Monitor configuration — update after first boot with actual output names
     programs.niri.settings.outputs = { };

     programs.home-manager.enable = true;

     home.stateVersion = hostConfig.stateVersion;
   }
   ```

5. **Commit and push** so the configuration is available to clone on the new machine.

### Phase 2: Prepare the new machine `[new machine]`

These steps require the new hardware.

1. **Install NixOS** using the standard installer (minimal or graphical). Boot into the fresh install.

2. **Clone the repo**:

   ```bash
   git clone https://github.com/mcpeanutbutter/nixos-config.git ~/nixos-config
   ```

3. **Generate `hardware-configuration.nix`** directly into the repo:

   ```bash
   nixos-generate-config --show-hardware-config > ~/nixos-config/hosts/<hostname>/hardware-configuration.nix
   ```

4. **Place the user age key** (needed to edit secrets, i.e. to add this host's key in Phase 3). It lives passphrase-protected at `~/.config/sops/age/keys.age`, never in plaintext. Copy the `AGE-SECRET-KEY-PQ-1…` line from your password manager, then:

   ```bash
   mkdir -p ~/.config/sops/age
   wl-paste | nix-shell -p age --run "age -p -o ~/.config/sops/age/keys.age"
   ```

   age asks for a passphrase. After the first switch, `SOPS_AGE_KEY_CMD` (set by `modules/home/core/sops.nix`) makes `sops` decrypt the key with `age -d`, prompting for the passphrase. Before that (and in shells opened before the switch), `age` is usually not on `PATH`: run `sops` inside `nix shell nixpkgs#age` after `export SOPS_AGE_KEY_CMD="age -d $HOME/.config/sops/age/keys.age"`. Without a working command sops gives no prompt, just "no master key was able to decrypt". The key's public half must match the `&jonas` anchor in `.sops.yaml`.

   If you don't have a user age key yet (first-time setup), generate a post-quantum one (`-pq`: hybrid ML-KEM-768 + X25519; classical `age1…` keys are not accepted in `.sops.yaml`) straight into the encrypted file, then copy the secret into your password manager (`age -d ~/.config/sops/age/keys.age`):

   ```bash
   nix-shell -p age --run "age-keygen -pq | age -p -o ~/.config/sops/age/keys.age"
   ```

   Then add the public key (printed by `age-keygen`) to `.sops.yaml` as the **first** recipient (sops tries recipients in order, so this keeps it to one passphrase prompt) and re-encrypt all secret files (see Phase 3, step 3).

### Phase 3: host key setup `[new machine]`

Required on every host: user-level secrets (git identities, SSH config) are decrypted by NixOS sops-nix too.

NixOS-level sops uses a **dedicated post-quantum age key** per host at `/var/lib/sops-nix/key.txt` (hybrid ML-KEM-768 + X25519). It is deliberately not derived from the SSH host key: `ssh-to-age` only yields classical X25519 keys. Do not use sops-nix's `sops.age.generateKey` either; it generates a classical key. The key has to exist before the first switch.

1. **Generate the host key** on the new machine:

   ```bash
   sudo mkdir -p /var/lib/sops-nix
   sudo nix-shell -p age --run "age-keygen -pq -o /var/lib/sops-nix/key.txt"
   sudo nix-shell -p age --run "age-keygen -y /var/lib/sops-nix/key.txt"
   ```

   The second command prints the `age1pq1…` public key. Don't back the private key up: every copy can decrypt all secrets. If it is lost, generate a new one and replace the host's anchor (steps 2–3).

2. **Add the host key to `.sops.yaml`** (on any machine with the user key, the new one included): a new `&<hostname> age1pq1…` anchor under `keys:` and `*<hostname>` in the `key_groups` age list.

3. **Re-encrypt all secret files** for the new recipient set, with a fresh data key:

   ```bash
   sops updatekeys -y secrets/secrets.yaml
   sops updatekeys -y secrets/ssh.yaml
   sops rotate -i secrets/secrets.yaml
   sops rotate -i secrets/ssh.yaml
   ```

4. Commit and push the updated `.sops.yaml` and re-encrypted secrets.

### Phase 4: Deploy `[new machine]`

1. **Pull the latest changes** (the repo was cloned in Phase 2):

   ```bash
   cd ~/nixos-config
   git pull
   ```

2. **Stage all files** — flake requires tracked files:

   ```bash
   git add .
   ```

3. **Build and switch** (a fresh NixOS install doesn't have flakes enabled, so pass the flag inline — the config enables them permanently after this):

   ```bash
   sudo NIX_CONFIG="experimental-features = nix-command flakes" nixos-rebuild switch --flake .#<hostname>
   ```

   The config sets no login password (no hash in a public repo; `users.mutableUsers` stays on). The user created by the installer keeps its password. If the user didn't exist before, set one before logging out: `sudo passwd <username>`.

4. **After first boot** — tune hardware-specific settings and rebuild:
   - **Monitor config**: check output names with `niri msg outputs` or `wlr-randr`, then update `programs.niri.settings.outputs` in `home/jonas/<hostname>/default.nix`.

   - **CPU temperature** (for waybar): there are two options depending on hardware. Set the relevant field in the host's config in `flake.nix`.

     **Option A — `thermalZone`** (Intel laptops and other systems with ACPI thermal zones):

     ```bash
     for zone in /sys/class/thermal/thermal_zone*; do
       echo "$(basename $zone): $(cat $zone/type)"
     done
     ```

     Look for `x86_pkg_temp` or similar. Use the zone number (e.g., `5` for `thermal_zone5`).

     **Option B — `hwmon`** (AMD desktops and other systems without thermal zones):

     ```bash
     for dir in /sys/class/hwmon/hwmon*; do
       echo "$(basename $dir): $(cat $dir/name)"
     done
     ```

     Look for `k10temp` (AMD) or similar. Then set `hwmon` in `flake.nix`:

     ```nix
     hwmon = {
       path = "/sys/devices/pci0000:00/0000:00:18.3/hwmon";  # readlink -f /sys/class/hwmon/hwmonN
       input = "temp1_input";  # Tctl (CPU control temp)
     };
     ```

     If neither applies, leave both as `null` to disable the temperature display.

5. **Commit and push** — the repo was cloned over HTTPS (read-only). To push, switch the remote to SSH and ensure the machine has an SSH key registered with your Git host:

   ```bash
   git remote set-url origin git@github.com:mcpeanutbutter/nixos-config.git
   git add .
   git commit -m "Add <hostname> host configuration"
   git push
   ```

### Troubleshooting

**"error: getting status of '/nix/store/.../<filename>': No such file or directory"**
You forgot `git add .` — flake can't see untracked files.

**Sops decryption failure at activation**

- Missing git identity / SSH include: these are user-owned NixOS sops secrets under `/run/secrets` (`ls -l /run/secrets/users/<username>/git`); see the NixOS-level check below.
- `sops` can't decrypt when editing: check that `~/.config/sops/age/keys.age` exists, that `SOPS_AGE_KEY_CMD` is set (open a new shell after the first switch), and that `age -d ~/.config/sops/age/keys.age | age-keygen -y` matches the `&jonas` entry in `.sops.yaml`.
- NixOS-level sops: check that `/var/lib/sops-nix/key.txt` exists and that `sudo age-keygen -y /var/lib/sops-nix/key.txt` matches the host's anchor in `.sops.yaml`. Ensure you ran `sops updatekeys` on all secret files.

**"attribute '<hostname>' missing"**
The hostname isn't in the `hosts` object or `nixosConfigurations` in `flake.nix`.

**Hardware issues after first boot**
Regenerate hardware config: `nixos-generate-config --show-hardware-config > hosts/<hostname>/hardware-configuration.nix`, rebuild, and check for missing firmware packages.

**Host reinstalled, sops broken**
A reinstall wipes `/var/lib/sops-nix/key.txt`. Generate a new one (Phase 3, step 1), update `.sops.yaml`, and re-encrypt all secret files.

## Secrets Management

### Two-key model

This configuration uses [sops-nix](https://github.com/Mic92/sops-nix) with **post-quantum age keys only**: hybrid ML-KEM-768 + X25519 (`age-keygen -pq`, public keys start with `age1pq1`). A file is only as strong as its weakest recipient, so `.sops.yaml` must never list a classical `age1…` key.

| Type         | Generated with                            | Used by                                          | Purpose                                                                       |
| ------------ | ----------------------------------------- | ------------------------------------------------ | ----------------------------------------------------------------------------- |
| **User key** | `age-keygen -pq`, kept in password manager | `sops` CLI only (`SOPS_AGE_KEY_CMD`)              | Editing secrets; not needed for activation                                   |
| **Host key** | `age-keygen -pq` on the host              | NixOS sops (`modules/nixos/services/sops.nix`)   | Decrypts all secrets at activation; user-level ones are owned by the user     |

### Key reference

| Key              | Path                          | Purpose                                                               |
| ---------------- | ----------------------------- | --------------------------------------------------------------------- |
| User private key | `~/.config/sops/age/keys.age` | Passphrase-protected (`age -p`); used by the `sops` CLI to edit secrets |
| Host private key | `/var/lib/sops-nix/key.txt`   | Root-only; decrypts secrets at activation                             |
| Public keys      | Listed in `.sops.yaml`        | Determine which keys can decrypt the secret files                     |

### Editing secrets

```bash
# Edit secrets (prompts for the passphrase of ~/.config/sops/age/keys.age):
sops secrets/secrets.yaml
sops secrets/ssh.yaml

# After changing keys in .sops.yaml, re-encrypt for the new recipient set
# and rotate the data key (updatekeys alone keeps the old data key):
sops updatekeys -y secrets/secrets.yaml
sops updatekeys -y secrets/ssh.yaml
sops rotate -i secrets/secrets.yaml
sops rotate -i secrets/ssh.yaml
```

Encrypted secret files (`secrets/*.yaml`) are safe to commit — only keys listed in `.sops.yaml` can decrypt them.

## Build Commands

```bash
# Build and switch to configuration
sudo nixos-rebuild switch --flake .#<hostname>

# Test configuration without making it the boot default
sudo nixos-rebuild test --flake .#<hostname>

# Build without activating
sudo nixos-rebuild build --flake .#<hostname>

# Update all flake inputs
nix flake update

# Update a specific input
nix flake update nixpkgs

# Check flake for errors
nix flake check
```

Home Manager is integrated as a NixOS module — it rebuilds automatically with `nixos-rebuild switch`. There's no separate `home-manager` command.

## Common Tasks

### Adding a user-level application

1. Create `modules/home-manager/programs/<appname>/default.nix`
2. Import it in `modules/home-manager/common/default.nix`

### Adding a system-level service

1. Create `modules/nixos/services/<servicename>/default.nix`
2. Import it in the relevant host's `hosts/<hostname>/default.nix`

### Adding a desktop-specific module

1. Create it in `modules/home-manager/desktop/<name>/` or `modules/nixos/desktop/<name>/`
2. Add conditional imports in `home/<username>/<hostname>/default.nix` or `hosts/<hostname>/default.nix`

## Architecture Notes

### mkNixosConfiguration

The `mkNixosConfiguration` function in `flake.nix` wires everything together for a given hostname and username. It automatically:

- Loads `hosts/<hostname>/` (NixOS config)
- Loads `home/<username>/<hostname>/` (Home Manager config)
- Passes `userConfig`, `hostConfig`, and module path variables to all modules

### Special arguments

NixOS modules receive: `inputs`, `outputs`, `hostname`, `userConfig`, `hostConfig`, `nixosModules`

Home Manager modules receive: `inputs`, `outputs`, `vscode-extensions`, `userConfig`, `hostConfig`, `nhModules`

### Overlays

Defined in `overlays/default.nix` and applied via `modules/nixos/common/`. Used for stable package imports (`pkgs.stable.*`) and custom package version overrides.

### stateVersion

Set in the host config object in `flake.nix` and referenced by both `system.stateVersion` and `home.stateVersion`. Should match the NixOS release the host was **first installed** with — do not bump it on upgrades.

## TODO

- **kanshi for automatic display switching**: Add a kanshi home-manager module (`modules/home-manager/desktop/kanshi/`) that auto-disables eDP-1 when an external monitor (e.g. DP-3) is connected, and re-enables it when undocked. kanshi uses wlr-output-management which niri supports. Could reuse `hostConfig.monitors` data to define per-host docking profiles.
