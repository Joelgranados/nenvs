/* SPDX-License-Identifier: GPL-3.0-only */

{
  description = "kernel dev flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    ccache.url = "github:Joelgranados/nenvs?dir=ccache";
    toolchain_ctl.url = "github:Joelgranados/toolchain_ctl";
    semcode.url = "github:Joelgranados/semcode?ref=15fd5a53ccaebdc5cc31cec163b64ef726ec2bb0";
  };

  outputs = { self, nixpkgs, ccache, toolchain_ctl, semcode, ... }:
    let
      pkgs = import nixpkgs { system = "x86_64-linux"; };
      system = "x86_64-linux";

      # clang for "make LLVM=1". Kbuild passes -nostdinc together with
      # -Werror=unused-command-line-argument, which turns the wrapper's then
      # unused -nostdlibinc into an error.
      #kernel_clang = pkgs.llvmPackages.clang.override (old: {
      #  extraBuildCommands = old.extraBuildCommands + ''
      #    substituteInPlace $out/nix-support/cc-cflags --replace-fail \
      #      -nostdlibinc \
      #      "--start-no-unused-arguments -nostdlibinc --end-no-unused-arguments"
      #  '';
      #});
    in {
      packages.${system}.semcode = semcode.packages.${system}.default;

      devShells.${system}.default = pkgs.mkShell {
        shellPkgs = with pkgs;
        [
          gnumake
          bison
          flex
          ncurses
          (pkgs.python3.withPackages (ppkgs: [
            ppkgs.alabaster
            ppkgs.sphinx
            ppkgs.pyyaml
            ppkgs.ply
            ppkgs.gitpython
          ]))
          pahole
          elfutils
          bc
          gdb
          openssl
          gcc14
          cpio
          kmod
          zlib
          clang-tools
          bash-language-server
          coccinelle
          man-pages
          git-filter-repo
          git
          pkg-config
          b4
          virtiofsd
          perl

          # These are for gcc-plugins to work
          gmp
          libmpc
          mpfr

          # LLVM=1 toolchain. Keep it after gcc14 so that cc/cpp stay GCC. lld
          # is the unwrapped one; the nix ld wrapper breaks the x86 boot link
          #kernel_clang
          llvmPackages.lld
          llvmPackages.llvm

          # to send mails with b4
          msmtp

          toolchain_ctl.packages.${system}.default
          semcode.packages.${pkgs.system}.default

        ] ++ ccache.devShells.${system}.default.shellPkgs ;
        packages = self.devShells.${system}.default.shellPkgs;
        shellHook = ''
          # Kbuild sets clang's --target; the wrapper would warn on every call
          export NIX_CC_WRAPPER_SUPPRESS_TARGET_WARNING=1
          # With LLVM=1 host tools would link through the unwrapped ld.lld and
          # miss the rpath to their nix libraries; link them with ld.bfd
          export HOSTLDFLAGS="-fuse-ld=bfd"
        '' + ccache.devShells.${system}.default.shellHook;
      };
    };
}
