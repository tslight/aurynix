# moonchild, logged into at boot, and what a desktop needs around it:
# sound, fonts, a browser locked down by policy, the user's dotfiles
{
  config,
  lib,
  pkgs,
  ...
}:
let
  user = config.aurynix.user;
  # librewolf, with the policies baked into it: telemetry, studies and
  # accounts off, uBlock Origin and Bitwarden forced in, the bookmarks.
  # in its own distribution/policies.json, over librewolf's: NixOS's
  # programs.firefox writes /etc/firefox, which librewolf doesn't read
  librewolf-policed = pkgs.librewolf.override { extraPolicies = import ./policies.nix; };
  # through a login shell, for home-manager's session variables
  # (EDITOR, BROWSER, qt's theme...): greetd runs it as is
  session = "${pkgs.bashInteractive}/bin/bash -lc 'exec moonchild'";
in
{
  # straight into moonchild, once per boot: the disk's passphrase was
  # the password. after that (quitting it, a crash, a logout) greetd
  # asks for the password, rather than handing the desktop to whoever
  # is there
  services.greetd = {
    enable = true;
    settings = {
      initial_session = {
        inherit user;
        command = session;
      };
      default_session.command = "${lib.getExe pkgs.tuigreet} --time --remember --cmd ${lib.escapeShellArg session}";
    };
  };
  # moonchild, its bar, and what they run: moonchild's own module
  programs.moonchild.enable = true;
  environment.systemPackages = [ librewolf-policed ];

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;
  };
  # at login, not when something first plays: by then the bar has
  # already asked for the volume, and found nobody
  systemd.user.services.wireplumber.wantedBy = [ "default.target" ];

  fonts = {
    packages = [ pkgs.nerd-fonts.dejavu-sans-mono ]; # yazi's icons
    fontconfig.defaultFonts.monospace = [ "DejaVu Sans Mono" ];
  };

  # what the home-manager dconf settings are written through
  programs.dconf.enable = true;

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    users.${user} = import ../home;
  };
}
