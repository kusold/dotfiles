{
  description = "kusold/dotfiles: chezmoi source and the tools to manage it";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { nixpkgs, ... }:
    let
      systems = [ "aarch64-darwin" "x86_64-darwin" "aarch64-linux" "x86_64-linux" ];
      forAll = f: nixpkgs.lib.genAttrs systems (system: f (import nixpkgs {
        inherit system;
        # 1Password CLI is unfree.
        config.allowUnfreePredicate = pkg: nixpkgs.lib.getName pkg == "1password-cli";
      }));
    in
    {
      devShells = forAll (pkgs: {
        default = pkgs.mkShellNoCC {
          packages = [
            pkgs.chezmoi
            pkgs.rage # age format; rage-keygen --pq for ML-KEM-768 + X25519 keys
            pkgs._1password-cli
            pkgs.gnupg # only for scripts/dotfiles-secret migrate-yadm
          ];
        };
      });
    };
}
