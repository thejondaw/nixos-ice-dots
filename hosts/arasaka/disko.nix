# Disk layout: EFI, encrypted swap (hibernation), encrypted XFS root
{ inputs, ... }:

let
  # TRIM through LUKS, no dm-crypt queues (NVMe); leaks used blocks, NOT content
  luksSettings = {
    allowDiscards = true;
    bypassWorkqueues = true;
  };
in
{
  imports = [ inputs.disko.nixosModules.disko ];

  disko.devices.disk.main = {
    type = "disk";
    device = "/dev/nvme0n1";
    content = {
      type = "gpt";
      partitions = {
        ESP = {
          size = "2G";
          type = "EF00";
          content = {
            type = "filesystem";
            format = "vfat";
            mountpoint = "/boot";
            mountOptions = [ "umask=0077" ];
          };
        };

        # Holds RAM image on hibernate: >= RAM
        swap = {
          size = "32G";
          content = {
            type = "luks";
            name = "cryptswap";
            settings = luksSettings;
            content.type = "swap";
          };
        };

        root = {
          size = "100%";
          content = {
            type = "luks";
            name = "cryptroot";
            settings = luksSettings;
            content = {
              type = "filesystem";
              format = "xfs";
              mountpoint = "/";
            };
          };
        };
      };
    };
  };
}
