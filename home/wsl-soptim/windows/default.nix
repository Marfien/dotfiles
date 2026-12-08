{ ... }:
let
  mountHome = "/mnt/c/Users/maha";
in
{
  windows = {
    enable = true;
    wingetPackages = [
      "DEVCOM.JetBrainsMonoNerdFont"
      "Spotify.Spotify"
      "Microsoft.PowerToys"
      "Anki.Anki"
      "AutoHotkey.AutoHotkey"
      "ahrm.sioyek"
      "wez.wezterm"
    ];
    copy = {
      "${mountHome}/.wslconfig" = ./.wslconfig;
      "${mountHome}/AppData/Roaming/Microsoft/Windows/Start Menu/Programs/Startup/mac-umlauts.ahk" =
        ./mac-umlauts.ahk;
    };
  };

}
