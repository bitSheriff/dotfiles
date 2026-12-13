{
  pkgs,
  ...
}:
let
  unblock_bluetooth = pkgs.writeShellApplication {
    name = "unblock-bluetooth";
    runtimeInputs = [ pkgs.util-linux ];
    text = ''
      sudo rfkill unblock bluetooth
    '';
  };
in
{
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
    settings = {
      General = {
        Experimental = true;
      };
    };
  };

  services.blueman.enable = true;
  environment.systemPackages = with pkgs; [
    bluez # provides bluetoothctl
    bluetui # TUI for bluetooth
    unblock_bluetooth
  ];
}
