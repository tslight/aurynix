# the user's dotfiles, for home-manager: rebuilt with the system, and
# put back as they are here on every switch. change them here
{
  osConfig,
  lib,
  pkgs,
  ...
}:
{
  home.stateVersion = osConfig.system.stateVersion;

  home.packages = with pkgs; [
    _7zz
    bottom
    chafa
    fd
    imagemagick
    ispell
    jq
    lsd
    mpv
    poppler-utils
    resvg
    ripgrep
    rclone
    xdg-utils
  ];

  home.sessionVariables = {
    ALTERNATE_EDITOR = "";
    BLOCK_SIZE = "human-readable";
    BROWSER = "librewolf";
  };
  home.sessionPath = [
    "$HOME/bin"
    "$HOME/.local/bin"
  ];

  programs.bash = {
    enable = true;
    historyControl = [
      "ignoreboth"
      "erasedups"
    ];
    historyFileSize = 999999;
    historySize = 999999;
    historyIgnore = [
      "h"
      "history"
      "[bf]g"
      "exit"
      "ll"
      "lla"
      "ls"
    ];
    shellOptions = [
      "autocd" # cd without cd. who knew?
      "checkjobs" # don't exit with jobs still running
      "dirspell" # correct directory spelling
      "globstar" # ** in filename context
      "cdspell" # correct minor cd spelling errors
      "checkwinsize" # update lines and columns when resizing
      "cmdhist" # multi line commands as one entry
      "dotglob" # dotfiles when expanding
      "extglob" # extended pattern matching
      "histappend" # don't overwrite the history file on exit
      "nocaseglob" # match filenames case insensitively
    ];
    shellAliases = {
      df = "df -h";
      du = "du -h";
      e = "emacs -nw";
      ec = "emacsclient -c -a '' -nw";
      g = "git";
      l = "ls -a";
      ll = "ls -la";
      lg = "lazygit";
      mkdir = "mkdir -p";
      pg = "pgrep -ail";
      pingg = "ping -c 1 google.com";
      se = "sudoedit";
      # this machine, rebuilt from the flake it was installed from
      rebuild = "sudo nixos-rebuild switch --flake ~/src/aurynix";
      dropbox_sync_to_device = "rclone sync dropbox: ~/db --progress";
      dropbox_sync_from_device = "rclone sync ~/db dropbox: --progress";
      dropbox_unmount = "fusermount3 -u $HOME/db";
      t = "tmux_create_or_attach";
    };
    initExtra = ''
      RED="\[\e[1;31m\]" GRN="\[\e[1;32m\]" YEL="\[\e[1;33m\]" MAG="\[\e[1;35m\]" OFF="\[\e[0m\]"
      if [ "$(id -u)" -eq 0 ]; then C=$RED; else C=$GRN; fi
      PS1="''${C}\u''${YEL}@''${C}\h''${YEL}:''${MAG}\W \n''${YEL}\$? \$ ''${OFF}"
      unset RED GRN YEL MAG OFF C
      complete -cf sudo
      complete -cf man
      stty -ixon # no ctrl-s/q flow control

      dropbox_mount() {
        rclone mount dropbox: "$HOME/db" \
          --vfs-cache-mode full \
          --vfs-cache-max-size "''${1:-10G}" \
          --vfs-cache-max-age 900h \
          --vfs-read-ahead 128M \
          --buffer-size 64M \
          --dir-cache-time 1m \
          --poll-interval 30s \
          --log-level NOTICE
      }
      tmux_create_or_attach() {
        if [ -z "$TMUX" ]; then
          tmux -q has-session && tmux attach -d || tmux -u
        else
          tmux new-session -d \; choose-tree -Zs
        fi
      }
    '';
  };

  programs.readline = {
    enable = true;
    variables = {
      bell-style = "none";
      colored-completion-prefix = true;
      colored-stats = true;
      completion-ignore-case = true;
      keyseq-timeout = 1200;
      show-all-if-ambiguous = true;
      show-all-if-unmodified = true;
      menu-complete-display-prefix = true;
    };
    bindings = {
      "TAB" = "menu-complete";
      "\\e[Z" = "menu-complete-backward";
      "\\en" = "history-search-forward";
      "\\ep" = "history-search-backward";
    };
  };

  programs.git = {
    enable = true;
    ignores = [
      ".DS_Store"
      ".localized"
      "desktop.ini"
      "*.swp"
      "*~"
      "*.o"
      "*.core"
      "\\#*"
      ".\\#*"
      "TAGS"
      "tags"
    ];
    settings = {
      user = {
        name = "~Not Toby";
        email = "oxff@sdf.org";
      };
      color.ui = true;
      diff = {
        noprefix = true;
        renames = false;
      };
      push.default = "current";
      pull.rebase = false;
      init.defaultBranch = "main";
      core = {
        autocrlf = false;
        whitespace = "trailing-space,space-before-tab";
      };
      alias = {
        a = "add -A";
        b = "branch -a";
        cl = "clone --single-branch --depth 1";
        cc = "checkout -b";
        cb = "checkout";
        cm = "commit -s -m";
        d = "diff --relative";
        f = "fetch --all";
        ll = "log --graph --oneline";
        l = "log --oneline -n 10";
        s = "status";
        p = "pull";
        P = "push";
      };
    };
  };

  programs.lazygit = {
    enable = true;
    settings = {
      update.method = "never"; # nix does updates
      disableStartupPopups = true;
      # lazygit runs in a floating tmux pane, which keeps ctrl+b
      keybinding.files.openStatusFilter = "F";
    };
  };

  programs.tmux = {
    enable = true;
    # vi in copy mode. tmux.conf puts emacs keys back at the prompt
    keyMode = "vi";
    mouse = true;
    baseIndex = 1; # windows and panes
    extraConfig = builtins.readFile ./tmux.conf;
  };

  programs.neovim = {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;
    initLua = ''
      vim.cmd.colorscheme("quiet")

      vim.g.mapleader = " "
      vim.keymap.set("n", "<leader>w", ':wall<cr>', { desc = "Write" })
      vim.keymap.set("n", "<leader>q", ':q!<cr>',   { desc = "Quit" })
      vim.keymap.set("n", "<leader>e", ':e ', { desc = "Edit" })
      vim.keymap.set("n", "<leader>b", ':b ', { desc = "Buffers" })
      vim.keymap.set("n", "<leader>n", ':bn<cr>', { desc = "Buffer Next" })
      vim.keymap.set("n", "<leader>p", ':bp<cr>', { desc = "Buffer Prev" })
      vim.keymap.set("n", "<leader>d", ':bd<cr>', { desc = "Buffer Delete" })
      vim.keymap.set("n", "<leader>t", ':terminal<cr>', { desc = "Terminal" })

      vim.opt.clipboard = 'unnamedplus'
      vim.opt.cursorline = true
      vim.opt.laststatus = 0
      vim.opt.number = true
      vim.opt.relativenumber = true
      vim.opt.undofile = true
      vim.opt.wrap = false
    '';
  };

  programs.emacs = {
    enable = true;
    package = pkgs.emacs-pgtk;
  };
  home.file.".emacs.d/init.el".source = ./init.el;
  home.file.".emacs.d/eshell/alias".text = ''
    alias cp cp -i $@*
    alias mv mv -i $@*
    alias rm rm -i $@*
    alias df df -h $@*
    alias du du -h $@*
    alias mkdir mkdir -p $@*
    alias g git $@*
    alias l ls -a $@*
    alias ll ls -aFloh $@*
    alias pg pgrep -l $@*
    alias pingg ping google.com
  '';

  programs.foot = {
    enable = true;
    settings = {
      main.font = "monospace:size=11";
      colors-dark = {
        background = "000000";
        foreground = "ffffff";
      };
    };
  };

  programs.yazi = {
    enable = true;
    settings.mgr.ratio = [
      1
      3
      5
    ];
    theme.mgr.border_symbol = " ";
  };

  programs.bat.enable = true;
  programs.fzf.enable = true;
  programs.zoxide.enable = true;

  # librewolf's prefs, read after its own for every profile. the
  # policies are the system's (modules/policies.nix)
  xdg.configFile."librewolf/librewolf/librewolf.overrides.cfg".text =
    builtins.readFile ./librewolf.overrides.cfg
    + lib.optionalString osConfig.aurynix.lowMemory (
      builtins.readFile ./librewolf.overrides.lowram.cfg
    );

  xdg.userDirs = {
    enable = true;
    createDirectories = true;
    desktop = "$HOME/desk";
    documents = "$HOME/doc";
    download = "$HOME/tmp";
    music = "$HOME/audio";
    pictures = "$HOME/img";
    publicShare = "$HOME/pub";
    templates = "$HOME/templates";
    videos = "$HOME/video";
    extraConfig.PROJECTS = "$HOME/src";
  };

  # librewolf for the web, pdfs and pictures. the file's home-manager's,
  # read-only: another browser asking to be the default can't change it
  xdg.mimeApps = {
    enable = true;
    defaultApplications = lib.genAttrs [
      "text/html"
      "application/xhtml+xml"
      "application/pdf"
      "x-scheme-handler/http"
      "x-scheme-handler/https"
      "x-scheme-handler/about"
      "x-scheme-handler/unknown"
      "image/png"
      "image/jpeg"
      "image/gif"
      "image/webp"
      "image/avif"
      "image/svg+xml"
    ] (_: "librewolf.desktop");
  };

  # dark everywhere, and emacs keys in gtk3's text boxes (librewolf's
  # too). gtk4 dropped key themes, and qt never had them; qt asks gtk
  dconf.settings."org/gnome/desktop/interface".gtk-key-theme = "Emacs";
  gtk = {
    enable = true;
    colorScheme = "dark";
    theme = {
      name = "Adwaita-dark";
      package = pkgs.gnome-themes-extra;
    };
    gtk2.extraConfig = ''gtk-key-theme-name = "Emacs"'';
    gtk3.extraConfig.gtk-key-theme-name = "Emacs";
  };
  qt = {
    enable = true;
    platformTheme.name = "gtk3";
  };
}
