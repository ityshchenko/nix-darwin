# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

There is no test suite or linter. Validation is a Nix evaluation and build.

- Build (does not change the system): `darwin-rebuild build --flake .#Ivans-MacBook-Pro`
- Flakes only see git-tracked files, so `git add` new files before building.
- Compare the build with the running system: `nix store diff-closures /run/current-system ./result`
- Inspect one option without building: `nix eval .#darwinConfigurations.Ivans-MacBook-Pro.config.<option>`
  (for example `homebrew.casks`, or `environment.variables`).
- Inspect the per-user profile: `nix eval --raw .#darwinConfigurations.Ivans-MacBook-Pro.config.home-manager.users.tihon.home.path`
- Secrets guard, also run by CI: `bash scripts/check-secrets.sh`
- Update inputs: `nix flake update` (single input: `nix flake update <name>`). See the README, "Updating".
- Switch: `sudo darwin-rebuild switch --flake .#Ivans-MacBook-Pro`. This needs a sudo password and
  Touch ID, so the user runs it. Do not attempt it from the agent.

The README has the full setup, key, and update procedures. Read it before touching secrets or the host key.

## Architecture

**Module wiring.** `flake.nix` imports `./modules` with `import-tree`, and every file is a flake-parts module.
Each file adds an attribute under `flake.modules.darwin.<name>` (`base`, `sops`, `packages`, `home`, `homebrew`,
`ibmbp`, `profile-*`). The host in `modules/hosts/darwin/ibmbp/default.nix` builds `darwinConfigurations."Ivans-MacBook-Pro"`
from an explicit list of those modules. A new module does nothing until it is added to that list.

**Host identity.** `modules/hosts/options.nix` defines `host.name` and `host.user.name` (`tihon`). Modules read the
user as `config.host.user.name`, not as a literal, so keep that pattern.

**Two package layers.**
- `modules/hosts/darwin/packages.nix` is `environment.systemPackages`: only what the system or root needs
  (git, openssh, vim, curlFull, python3).
- Everything else is per-user. `modules/hosts/darwin/home.nix` wires home-manager with `useUserPackages`, so user
  packages land in `/etc/profiles/per-user/tihon`. The packages themselves are in `modules/profiles/*.nix`.

**Profiles merge.** Each profile sets `home-manager.users.<user>.home.packages` and/or `homebrew.casks`. Lists from
all listed profiles concatenate, so a profile can be added or removed by editing the host list alone. The
`python` profile also owns the Python wrappers and the uv environment variables. Its `versionedBin` helper exists
because each interpreter ships `bin/idle`, `bin/pydoc`, and so on, which collide when installed together.

**Homebrew is partly Nix-managed.** `homebrew.nix` uses nix-homebrew, with taps pinned as flake inputs and
`mutableTaps = false`. Casks are declared only in profiles. `cleanup = "uninstall"` removes any installed cask that no
profile declares. Never change this to `"zap"`: zap deletes user data such as Steam libraries and Rancher VMs. When
moving an app from a cask to nix, add it to a profile first, then remove the cask, so nothing is uninstalled before
its replacement exists.

**Secrets.** `modules/general/sops.nix` uses sops-nix with `secrets.yaml`. Activation decrypts with a root-only
host key at `/var/lib/sops-nix/key.txt`, which is not in the repo and is required for activation. Interactive edits use
the Secure Enclave and YubiKey recipients in `.sops.yaml`. Never commit plaintext secrets or age private keys.
`scripts/check-secrets.sh` enforces this in CI.

**Versions move together.** `nixpkgs`, `nix-darwin`, and `home-manager` track the `26.05` release branches and must
stay aligned. A package that is missing for `aarch64-darwin` fails the build with "not available on the requested
hostPlatform". Check it first with `lib.meta.availableOn`.

**Known gotchas.**
- nixpkgs `rancher` is the Rancher Server CLI. Rancher Desktop is a cask.
- nixpkgs `jetbrains-toolbox` downloads can return 404, so that cask stays in Homebrew.

**Updates.** `.github/workflows/update-flake.yml` opens a weekly PR with an updated `flake.lock`. That PR does not
trigger the `secrets-check` workflow, so run `scripts/check-secrets.sh` on it before merging.
