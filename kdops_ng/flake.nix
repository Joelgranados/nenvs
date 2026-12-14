/* SPDX-License-Identifier: GPL-3.0-only */
{
  description = "kdevops-ng shell dev flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    env_shell.url = "github:Joelgranados/nenvs?dir=env_shell";
    kernel_base.url = "github:Joelgranados/nenvs?dir=kernel_base";

    # This is dagu 2.28.1
    dagu.url = "github:Joelgranados/dagu?ref=64b3cf4b6fb7504b3a57432cfa2ca73754713dac";
  };

  outputs = { self, nixpkgs, env_shell, kernel_base, dagu, ... }:
    let
      pkgs = import nixpkgs {
        system = "x86_64-linux";
        config.allowUnfree = true;
      };
      system = "x86_64-linux";
    in {
      packages.${system}.dagu = dagu.packages.${system}.default;

      devShells.${system}.default = pkgs.mkShell {
        packages = [
          pkgs.bash-language-server
          pkgs.socat
          pkgs.cdrtools
          pkgs.bash
          pkgs.shellcheck

          dagu.packages.${system}.default
        ]
        ++ kernel_base.devShells.${system}.default.shellPkgs
        ;

        shellHook = ''
          NIX_ENV_SHELL_PROMPT_PREFIX="%F{yellow}(KDOPS-NG)"
        ''
        + kernel_base.devShells.${system}.default.shellHook
        + env_shell.devShells.${system}.default.shellHook
        ;
      };
    };
}
