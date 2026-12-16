{ pkgs, ... }:
let
  mountPath = "/mnt/c";
in
{
  imports = [
    ./shell.nix
    ./claude
    ./go.nix
    ./gradle.nix
    ./neovim.nix
    ./windows
    ./ssh.nix
    ./term.nix
    ./git.nix
  ];
  home = {
    sessionPath = [
      "${mountPath}/WINDOWS"
      "${mountPath}/WINDOWS/system32"
      "${mountPath}/WINDOWS/System32/WindowsPowerShell/v1.0/"
    ];

    packages = with pkgs; [
      awscli2
      xclip
      glab
    ];
  };
}
