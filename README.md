# nix-darwin

Flake for `Ivans-MacBook-Pro` (aarch64-darwin, user `tihon`). Layout follows
[MatthiasBenaets/nix-config](https://github.com/MatthiasBenaets/nix-config):
flake-parts + import-tree, every file under `modules/` is a flake-parts module.

```
flake.nix                         inputs; imports ./modules via import-tree
modules/general/                  nix, nixpkgs, state version, sops, flake-parts option
modules/hosts/options.nix         `host` option (name, user, system)
modules/hosts/darwin/ibmbp/       darwinSystem "Ivans-MacBook-Pro", defaults, TouchID sudo
modules/hosts/darwin/packages.nix systemPackages
modules/hosts/darwin/homebrew.nix nix-homebrew taps, casks, brews, masApps
modules/shells.nix                devShell with sops + age plugins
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
