{
  description = "kusold/dotfiles: chezmoi source and the tools to manage it";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs, ... }:
    let
      systems = [ "aarch64-darwin" "x86_64-darwin" "aarch64-linux" "x86_64-linux" ];
      forAll = f: nixpkgs.lib.genAttrs systems (system: f (import nixpkgs {
        inherit system;
        # 1Password CLI is unfree.
        config.allowUnfreePredicate = pkg: nixpkgs.lib.getName pkg == "1password-cli";
      }));
    in
    {
      # Render every scope on every OS with --skip-secrets; fails on template errors.
      checks = forAll (pkgs: {
        render = pkgs.runCommandLocal "dotfiles-check-render"
          { nativeBuildInputs = [ pkgs.chezmoi ]; }
          ''
            export HOME=$TMPDIR
            bash ${./scripts/check-render} ${self}
            touch $out
          '';
      });

      devShells = forAll (pkgs: {
        default = pkgs.mkShellNoCC {
          packages = [
            pkgs.chezmoi
            pkgs.rage # age format; rage-keygen --pq for ML-KEM-768 + X25519 keys
            pkgs._1password-cli
            pkgs.gnupg # only for scripts/dotfiles-secret migrate-yadm
            pkgs.prek # pre-commit hooks (.pre-commit-config.yaml)
            pkgs.gitleaks # secret scanner; .gitleaks.toml
          ];
          # Install the gitleaks pre-commit hook, so a fresh clone is guarded
          # from its first `nix develop`. Idempotent.
          shellHook = ''
            if git rev-parse --git-dir >/dev/null 2>&1; then
              prek install --quiet >/dev/null 2>&1 || echo "warning: prek install failed" >&2
            fi
          '';
        };
      });
    };
}
