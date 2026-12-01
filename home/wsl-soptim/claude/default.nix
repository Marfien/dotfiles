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
  apiKeyHelper =
    pkgs.writeShellScript "claude-api-key"
      # bash
      ''
        cat "${config.xdg.configHome}/claude/api-key"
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
      };
      jdtls = {
        command = "${pkgs.jdt-language-server}/bin/jdtls";
        extensionToLanguage.".java" = "java";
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
      inherit apiKeyHelper;
      env = {
        ANTHROPIC_BASE_URL = "https://llm-bedrock-proxy.soptim.net";
        ANTHROPIC_DEFAULT_OPUS_MODEL = "claude-opus-5-5";
        ANTHROPIC_DEFAULT_SONNET_MODEL = "claude-sonnet-5-5";
        ANTHROPIC_DEFAULT_HAIKU_MODEL = "claude-haiku-5-5";
        CLAUDE_CODE_DISABLE_EXPERIMENTAL_BETAS = "1";
        DISABLE_INSTALL_GITHUB_APP_COMMAND = "1";
        DISABLE_LOGIN_COMMAND = "1";
        CLAUDE_CODE_DISABLE_FEEDBACK_SURVEY = "1";
        CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC = "1";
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
        "team-atlas-skills@team-atlas-skills-marketplace" = true;
      };
      extraKnownMarketplaces = {
        academic-research-skills.source = {
          source = "github";
          repo = "Imbad0202/academic-research-skills";
        };
        soptim-ds.source = {
          source = "git";
          url = "git@git-ac.soptim.net:ai-tech-public/marketplace.git";
        };
        team-atlas-skills-marketplace = {
          source = {
            source = "git";
            url = "git@git-ac.soptim.net:DS/atlas/team-atlas-skills-marketplace.git";
          };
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
      hooks = {
        Notification = [ (mkNotifyHook "Waiting for input...") ];
        Stop = [ (mkNotifyHook "Task completed") ];
        SubagentStop = [ (mkNotifyHook "Subagent done") ];
      };
    };
  };
}
