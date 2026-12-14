/* SPDX-License-Identifier: GPL-3.0-only */

{
  description = "ccache dev flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
  };

  outputs = { self, nixpkgs, ... }:
    let
      pkgs = import nixpkgs { system = "x86_64-linux"; };
      system = "x86_64-linux";

      # compiler-named links; ccache runs the next match in PATH
      ccache_links = pkgs.runCommand "ccache-links" { } ''
        mkdir -p $out/bin
        for c in cc c++ gcc g++ clang clang++; do
          ln -s ${pkgs.ccache}/bin/ccache $out/bin/$c
        done
      '';
    in {
      devShells.${system}.default = pkgs.mkShell {
        shellPkgs = with pkgs; [ ccache ];
        packages = self.devShells.${system}.default.shellPkgs;
        shellHook = ''
          export PATH=${ccache_links}/bin:${pkgs.ccache}/bin:$PATH
          export CCACHE_DIR=~/.cache/.ccache
          mkdir -p $CCACHE_DIR
        '';
      };
    };
}
