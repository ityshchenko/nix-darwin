# nix-darwin

Flake for `Ivans-MacBook-Pro` (aarch64-darwin, user `tihon`). Layout follows
[MatthiasBenaets/nix-config](https://github.com/MatthiasBenaets/nix-config):
flake-parts + import-tree, every file under `modules/` is a flake-parts module.

```
flake.nix                         inputs; imports ./modules via import-tree
modules/general/                  nix, nixpkgs, state version, sops, flake-parts option
modules/hosts/options.nix         `host` option (name, user, system)
modules/hosts/darwin/ibmbp/       darwinSystem "Ivans-MacBook-Pro", defaults, TouchID sudo, profile list
modules/hosts/darwin/packages.nix systemPackages (system-wide tools only)
modules/hosts/darwin/home.nix     home-manager wiring (per-user packages come from profiles)
modules/hosts/darwin/homebrew.nix nix-homebrew taps, brews, masApps, cleanup policy
modules/profiles/                 package groups: common, entertainment, cad, python, homelab
modules/shells.nix                devShell with sops + age plugins
scripts/check-secrets.sh          fails if anything but sops-encrypted secrets is tracked
.github/workflows/                secrets-check (CI) and update-flake (weekly lock PR)
secrets.yaml                      sops-encrypted secrets (only data is encrypted)
.sops.yaml                        age recipients
```

## Restore on a new Mac

1. Install Xcode Command Line Tools (Homebrew needs them):

   ```bash
   xcode-select --install
   ```

2. Install Nix (Lix, the same installer this Mac uses), then clone this repo.
   One line:

   ```bash
   curl -sSf -L https://install.lix.systems/lix | sh -s -- install --no-confirm && export PATH="/nix/var/nix/profiles/default/bin:$PATH" && nix shell nixpkgs#git -c git clone <REPO_URL> ~/.config/nix-darwin
   ```

   This pipes a remote script into `sh`; read it first if you prefer.

3. Get `sops` and `age` for the key steps (they become system packages after switching):

   ```bash
   cd ~/.config/nix-darwin && nix shell nixpkgs#age nixpkgs#sops nixpkgs#age-plugin-se nixpkgs#age-plugin-yubikey
   ```

4. Create the host key (see [One-time host key setup](#one-time-host-key-setup)).
   The Secure Enclave key is bound to the old Mac and cannot be used here, so:
   - Generate a new Secure Enclave identity on this Mac: `age-plugin-se keygen --access-control=any-biometry -o ~/.config/sops/age/se-key.txt`
   - Add the new SE recipient and the host recipient to `.sops.yaml`.
   - Re-encrypt with the YubiKey, which is still valid: `sops updatekeys -y secrets.yaml`.
   - Commit the updated `.sops.yaml` and `secrets.yaml`, so the old SE recipient is gone.

5. Switch. The first run uses `nix run`, because `darwin-rebuild` is not on PATH yet:

   ```bash
   sudo nix run nix-darwin/nix-darwin-26.05#darwin-rebuild -- switch --flake .#Ivans-MacBook-Pro
   ```

   Activation fails without the host key from step 4.

## Build and switch

```bash
darwin-rebuild build --flake .#Ivans-MacBook-Pro
sudo darwin-rebuild switch --flake .#Ivans-MacBook-Pro
```

Flakes only see git-tracked files: `git add` new files before building.

## Profiles (package groups)

Packages for the user live in profiles under `modules/profiles/`. Each profile is a
darwin module that adds to `home-manager.users.<user>.home.packages` and/or
`homebrew.casks`. List values merge, so profiles can be combined freely.

| Profile | Contents |
| --- | --- |
| `profile-common` | browsers, password manager, comms, GitHub CLI, sops/age tooling |
| `profile-entertainment` | media players, yt-dlp, ffmpeg; Steam, Battle.net casks |
| `profile-cad` | OrcaSlicer, FreeCAD, Autodesk Fusion casks |
| `profile-python` | uv (pinned to installed interpreters), Python 3.12–3.15, PlatformIO, cloc |
| `profile-homelab` | kubectl, krew, opentofu, Freelens, WinBox, nmap, hardware tools; Rancher Desktop, RustDesk casks |

The host chooses its profiles in `modules/hosts/darwin/ibmbp/default.nix`
(the `modules` list). To add a profile: create the file, `git add` it, add its
name to that list, then build.

System-wide tools (`git`, `openssh`, `vim`, `curlFull`, `python3`) stay in
`modules/hosts/darwin/packages.nix`, because the system or root uses them.

Some apps have no nixpkgs build on aarch64-darwin, so they stay casks:
RustDesk and FreeCAD in nixpkgs do not support this platform, and JetBrains
Toolbox' nixpkgs download returns 404. Also, nixpkgs' `rancher` is the Rancher
Server CLI, not Rancher Desktop, so that app is a cask.

`homebrew.onActivation.cleanup = "uninstall"` removes any cask not declared
in a profile on switch. Keep `uninstall` rather than `zap`: `zap` also deletes
user data such as Steam libraries and Rancher VMs. Move a cask into a profile
before removing it from the list, so the app is not lost.

## Updating

Nothing updates on its own. Each package moves only when `flake.lock` changes,
and that happens in one of three ways.

### Weekly automatic PR

`.github/workflows/update-flake.yml` runs every Monday at 05:00 UTC and opens a
PR titled "flake.lock: weekly update" with the new lock file. You can also run it
from the Actions tab with "Run workflow".

Before merging:

1. Check the diff of `flake.lock` (or the PR description, which lists the changed inputs).
2. The `secrets-check` CI workflow does not run on this PR, because PRs opened by
   the default `GITHUB_TOKEN` do not trigger other workflows. Run it locally on
   the branch: `bash scripts/check-secrets.sh`.
3. Build and switch (below) on the Mac.

The repo must allow Actions to open PRs: Settings → Actions → General →
"Allow GitHub Actions to create and approve pull requests".

### Manual update, with a version diff

```bash
cd ~/.config/nix-darwin
nix flake update                                        # all inputs
darwin-rebuild build --flake .#Ivans-MacBook-Pro
nix store diff-closures /run/current-system ./result    # what changes, package by package
sudo darwin-rebuild switch --flake .#Ivans-MacBook-Pro
```

To update one input only, pass its name: `nix flake update nixpkgs`,
`nix flake update home-manager`.

### Homebrew casks

Taps are pinned as flake inputs (`homebrew-core`, `homebrew-cask`, with
`mutableTaps = false`). `upgrade = true` only upgrades to versions in those
pinned taps. To get newer cask versions:

```bash
nix flake update homebrew-cask homebrew-core
```

Casks marked `greedy = true` can also update themselves outside of Nix.

### What Nix does not update

- **macOS itself:** use System Settings or `softwareupdate`.
- **Mac App Store apps** (`masApps`): updated through the App Store.
- **Python interpreters:** versions follow the nixpkgs release branch
  (`nixpkgs-26.05-darwin`). Moving to a newer branch is a deliberate change to the
  `nixpkgs.url` input, not part of a routine update.

## Secrets (sops + age)

The recipients match [ityshchenko/homelab](https://github.com/ityshchenko/homelab)
(`docs/SECRETS.md`). Any one private key can decrypt `secrets.yaml`:

| Recipient | Where the private key lives | Used for |
| --- | --- | --- |
| Secure Enclave `age1se1q26vq8…` | this Mac, Touch ID (age-plugin-se) | interactive edit |
| YubiKey `age1yubikey1qgmecct…` | PIN + touch | backup / interactive |
| Host key | `/var/lib/sops-nix/key.txt`, root-only | activation-time decrypt |

The host key exists because `darwin-rebuild` runs as root and non-interactively,
so it cannot use Touch ID or the YubiKey. It is a separate, Mac-only key and is
never stored in the repo.

### One-time host key setup

```bash
nix shell "github:NixOS/nixpkgs/nixpkgs-26.05-darwin#age" -c bash -c '
  sudo mkdir -p /var/lib/sops-nix
  sudo "$(command -v age-keygen)" -o /var/lib/sops-nix/key.txt
  sudo chmod 0600 /var/lib/sops-nix/key.txt
  sudo "$(command -v age-keygen)" -y /var/lib/sops-nix/key.txt   # prints the public recipient
'
```

`age` is not on PATH until the first successful switch, so `nix shell` supplies it.
`sudo` resets PATH, so the command path is resolved before `sudo` runs.

Add the public `age1…` key to `.sops.yaml`, then re-encrypt:

```bash
nix develop -c sops updatekeys -y secrets.yaml   # decrypts with Touch ID / YubiKey
```

Activation fails without this key file.

### Editing secrets

```bash
export LANG=en_US.UTF-8   # age-plugin-yubikey panics on locale overrides such as en_US@rg=...
nix develop                # puts age-plugin-se and age-plugin-yubikey on PATH
sops secrets.yaml          # opens decrypted in $EDITOR, re-encrypts on save
```

`SOPS_AGE_KEY_FILE` is set to `~/.config/sops/age/keys.txt` in the system
environment, because macOS sops otherwise looks in
`~/Library/Application Support/`.

Nix `ykman` aborts on macOS 27 (libffi). It is not needed: the plugin talks to
the card directly.

### Current secrets

| Key in `secrets.yaml` | Deployed to | Status |
| --- | --- | --- |
| `nix-access-tokens` | `/run/secrets/nix-access-tokens` (root) | placeholder; **not wired** into nix yet |
| `tailscale-authkey` | `/run/secrets/tailscale-authkey` (tihon) | placeholder |
| `example` | `/run/secrets/example` (tihon) | placeholder, shows the pattern |

Replace the placeholders with `sops secrets.yaml`.

To use the GitHub token, add to `modules/general/sops.nix`:

```nix
nix.extraOptions = "!include ${config.sops.secrets.nix-access-tokens.path}";
```

Store the value as `access-tokens = github.com=<token>`. Do not wire it while
the value is still `REPLACE_ME`: GitHub rejects the bad token and flake fetches fail.

`services.tailscale` has no auth-key option, so the Tailscale key is only
decrypted. Use it with `sudo tailscale up --auth-key file:/run/secrets/tailscale-authkey`.

### Rotation

If the Mac is lost, recover with the YubiKey. Its PIN and PUK belong in the
password manager. To remove a recipient, edit `.sops.yaml` and run
`sops updatekeys -y secrets.yaml`.
