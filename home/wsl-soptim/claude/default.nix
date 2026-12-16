{ pkgs, config, ... }:
let
  notifyScript =
    pkgs.writeShellScript "notify-windows"
      # bash
      ''
        # Prefer the message from the hook's JSON payload, fall back to $1
        payload=$(cat)
        message=$(printf '%s' "$payload" | ${pkgs.jq}/bin/jq -r '.message // empty' 2>/dev/null)
        message="''${message:-$1}"
        # PowerShell single-quoted strings escape ' by doubling it
        message=''${message//\'/\'\'}
        (powershell.exe -NoProfile -Command "
        Add-Type -AssemblyName System.Windows.Forms
        Add-Type -AssemblyName System.Drawing
        \$notification = New-Object System.Windows.Forms.NotifyIcon
        \$notification.Icon = [System.Drawing.SystemIcons]::Information
        \$notification.BalloonTipTitle = 'Claude Code'
        \$notification.BalloonTipText = '$message'
        \$notification.Visible = \$true
        \$notification.ShowBalloonTip(5000)
        Start-Sleep -Seconds 6
        \$notification.Dispose()
        " >/dev/null 2>&1 &)
      '';
  # Denies shell writes (redirects, heredocs, tee, sed -i, truncate, dd of=)
  blockShellWrites =
    pkgs.writeShellScript "block-shell-writes"
      # bash
      ''
        cmd=$(${pkgs.jq}/bin/jq -r '.tool_input.command // empty')
        # Harmless redirects: fd duplication, /dev/null and $TMPDIR targets
        stripped=$(printf '%s' "$cmd" | ${pkgs.gnused}/bin/sed -E \
          -e 's/[0-9]*>&[0-9-]+//g' \
          -e 's/[0-9&]*>>?[[:space:]]*(\/dev\/null|"?\$\{?TMPDIR\}?"?)//g')
        sep='(^|[[:space:];&|])'
        pattern=">|(^|[^<])<<-?[[:space:]]*[^<[:space:]]"
        pattern="$pattern|''${sep}(tee|truncate)([[:space:]]|$)"
        pattern="$pattern|''${sep}sed[[:space:]]+([^;&|]*[[:space:]])?(-[a-zA-Z]*i|--in-place)"
        pattern="$pattern|''${sep}dd[[:space:]].*of="
        if printf '%s' "$stripped" | ${pkgs.gnugrep}/bin/grep -Eq "$pattern"; then
          echo "Write operations via shell are forbidden. Use the Write/Edit tools." >&2
          if printf '%s' "$cmd" | ${pkgs.gnugrep}/bin/grep -Eq "''${sep}git[[:space:]]+commit([[:space:]]|$)"; then
            echo "Hint: write the commit message to a temp file in \$TMPDIR with Write, then run git commit -F <file>." >&2
          fi
          exit 2
        fi
      '';
  mkNotifyHook = msg: {
    hooks = [
      {
        type = "command";
        command = ''${notifyScript} "${msg}"'';
      }
    ];
  };
in
{
  home.file.".claude/CLAUDE.md".source = ./CLAUDE.md;
  home.packages = with pkgs; [
    bubblewrap
    socat
  ];
  programs.claude-code = {
    enable = true;
    configDir = "${config.home.homeDirectory}/.claude";
    # Referenced by store path: available to claude only, not on any PATH
    lspServers = {
      gopls = {
        command = "${pkgs.gopls}/bin/gopls";
        extensionToLanguage.".go" = "go";
        settings.gopls.buildFlags = [ "-tags=integration" ];
      };
      jdtls = {
        command = "${pkgs.jdt-language-server}/bin/jdtls";
        args = [
          "--jvm-arg=-Xmx3G"
          "--jvm-arg=-javaagent:${pkgs.lombok}/share/java/lombok.jar"
        ];
        extensionToLanguage.".java" = "java";
        settings.java = {
          configuration = {
            updateBuildConfiguration = "automatic";
            runtimes = [
              {
                name = "JavaSE-1.8";
                path = "${pkgs.jdk8}/lib/openjdk";
              }
              {
                name = "JavaSE-17";
                path = "${pkgs.jdk17}/lib/openjdk";
              }
              {
                name = "JavaSE-21";
                path = "${pkgs.jdk21}/lib/openjdk";
              }
            ];
          };
          eclipse.downloadSources = true;
          maven.downloadSources = true;
          maxConcurrentBuilds = 8;
        };
      };
      vtsls = {
        command = "${pkgs.vtsls}/bin/vtsls";
        args = [ "--stdio" ];
        extensionToLanguage = {
          ".ts" = "typescript";
          ".tsx" = "typescriptreact";
          ".js" = "javascript";
          ".jsx" = "javascriptreact";
          ".mjs" = "javascript";
          ".cjs" = "javascript";
        };
      };
      lua-language-server = {
        command = "${pkgs.lua-language-server}/bin/lua-language-server";
        extensionToLanguage.".lua" = "lua";
      };
      tofu-ls = {
        command = "${pkgs.tofu-ls}/bin/tofu-ls";
        args = [ "serve" ];
        extensionToLanguage = {
          ".tf" = "terraform";
          ".tfvars" = "terraform-vars";
          ".tofu" = "opentofu";
        };
      };
      nixd = {
        command = "${pkgs.nixd}/bin/nixd";
        extensionToLanguage.".nix" = "nix";
      };
      gitlab-ci-ls = {
        command = "${pkgs.gitlab-ci-ls}/bin/gitlab-ci-ls";
        extensionToLanguage.".gitlab-ci.yml" = "yaml.gitlab";
      };
    };
    settings = {
      env = {
        CLAUDE_CODE_ENABLE_TELEMETRY = "0";
        CLAUDE_CODE_DISABLE_FEEDBACK_SURVEY = "1";
        ENABLE_TOOL_SEARCH = "1";
        DISABLE_AUTOUPDATER = "1";
      };
      permissions.deny = [
        "Edit(/etc/claude-code/managed-settings.json)"
        "Edit(~/.claude/settings.json)"
        "Edit(~/.claude/settings.local.json)"
        "Edit(**/.claude/settings.json)"
        "Edit(**/.claude/settings.local.json)"
        "Edit(~/.claude/claude_desktop_config.json)"
      ];
      model = "sonnet";
      effortLevel = "medium";
      enabledPlugins = {
        "mattpocock-skills@claude-plugins-official" = true;
        "atlas@soptim-plugins" = true;
      };
      extraKnownMarketplaces = {
        academic-research-skills.source = {
          source = "github";
          repo = "Imbad0202/academic-research-skills";
        };
        soptim-plugins.source = {
          source = "git";
          url = "git@git-ac.soptim.net:ai-tech-public/public-marketplace.git";
        };
      };
      sandbox = {
        enabled = true;
        failIfUnavailable = true;
        allowUnsandboxedCommands = false;
        filesystem = {
          allowWrite = [
            "~/workspace"
            "/tmp/claude"
          ];
          denyRead = [ "~" ];
          allowRead = [
            "~/workspace"
            "/tmp/claude"
            "/usr"
            "/opt"
            "~/go"
            "~/.config/git"
          ];
        };
      };
      tui = "fullscreen";
      theme = "auto";
      editorMode = "vim";
      awaySummaryEnabled = false;
      hooks = {
        PreToolUse = [
          {
            matcher = "Bash";
            hooks = [
              {
                type = "command";
                command = "${blockShellWrites}";
              }
            ];
          }
        ];
        Notification = [ (mkNotifyHook "Waiting for input...") ];
        Stop = [ (mkNotifyHook "Task completed") ];
      };
    };
  };
}
