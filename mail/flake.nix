/* SPDX-License-Identifier: GPL-3.0-only */

{
  description = "mail flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    env_shell.url = "github:Joelgranados/nenvs?dir=env_shell";
    aiagent_base.url = "github:Joelgranados/nenvs?dir=aiagent_base";
  };

  outputs = { self, nixpkgs, env_shell, aiagent_base, ... }:
    let
      pkgs = import nixpkgs { system = "x86_64-linux"; };
      system = "x86_64-linux";
      # Make sure Lei is in the aigent path
      aigent_path = "${pkgs.lib.makeBinPath [ pkgs.public-inbox ]}:${aiagent_base.aigentPath}";
    in {
      packages.${system}.default = pkgs.stdenv.mkDerivation {
        pname = "lei-q-db";
        version = "0.0.1";
        src = ./.;
        installPhase = ''
          mkdir -p $out/bin
          cp lei-q-db $out/bin/lei-q-db
          chmod +x $out/bin/lei-q-db
        '';
      };

      devShells.${system}.default = pkgs.mkShell {
        shellPkgs = with pkgs;
        [
          fzf
          neomutt
          mailcap
          luakit
          isync
          msmtp
          notmuch
          notmuch-mutt
          jq
          w3m
          public-inbox
          abook
          xdg-utils
          zathura
          python312Packages.icalendar
        ];
        packages = self.devShells.${system}.default.shellPkgs
          ++ aiagent_base.devShells.${system}.default.shellPkgs
          ++ [self.packages.${system}.default];

        shellHook = ''

          NIX_MAIL_MUTTRC_DIR=''${NIX_MAIL_MUTTRC_DIR:-$HOME/Mail/.config};
          NIX_MAIL_SYNC_SH=''${NIX_MAIL_SYNC_SH:-$NIX_MAIL_MUTTRC_DIR/sync.sh};
          NIX_ENV_SHELL_PROMPT_PREFIX="%F{green}(MAIL)"
          NIX_ENV_SHELL_ZSHRC_PREFIX="
            alias mailw='neomutt -F ''${NIX_MAIL_MUTTRC_DIR}/.muttrc_w';
            alias mailp='neomutt -F ''${NIX_MAIL_MUTTRC_DIR}/.muttrc_p';
            alias mailsync=''${NIX_MAIL_SYNC_SH};
            alias lei-stage-a='lei q -v -o ~/Mail/fastmail/lei-staging --dedup=mid -t --no-save -I https://lore.kernel.org/all';
            alias lei-stage='lei q -v -o ~/Mail/fastmail/lei-staging --dedup=mid -t --no-save';
            alias aigent='sb_claude \
              --ro-bind "$HOME"/.gitconfig.user "$HOME"/.gitconfig.user \
              --ro-bind "$HOME"/.notmuch-config "$HOME"/.notmuch-config \
              --setenv PATH "${aigent_path}" \
              ${aiagent_base.packages.${system}.claude}/bin/claude';

            # Avoid confusions about where the tmpdir is. It will restart with lei cmd
            lei daemon-kill
          "
        ''
        + aiagent_base.devShells.${system}.default.shellHook
        + env_shell.devShells.${system}.default.shellHook
        ;
      };
    };
}
