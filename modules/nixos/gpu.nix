# graphics drivers, switched by `gpu` in host.nix
{
  host,
  inputs,
  lib,
  ...
}:

let
  inherit (host) gpu;
  hw = inputs.nixos-hardware.nixosModules;
in
{
  imports =
    lib.optional gpu.intel hw.common-gpu-intel
    ++ lib.optional gpu.amd hw.common-gpu-amd
    ++ lib.optional gpu.nvidia hw.common-gpu-nvidia-nonprime;

  config = lib.mkMerge [
    # video decoding: the integrated GPU first, it uses less power
    (lib.mkIf (gpu.intel || gpu.amd || gpu.nvidia) {
      environment.sessionVariables.LIBVA_DRIVER_NAME =
        if gpu.intel then
          "iHD"
        else if gpu.amd then
          "radeonsi"
        else
          "nvidia";
    })

    # open kernel module: GeForce RTX 20xx (Turing) and newer; older cards need false
    (lib.mkIf gpu.nvidia { hardware.nvidia.open = lib.mkDefault true; })

    # PRIME offload: the built-in GPU draws the desktop, NVIDIA powers off when idle
    (lib.mkIf (gpu.prime != null) {
      assertions = [
        {
          assertion = gpu.nvidia && (gpu.intel || gpu.amd);
          message = "gpu.prime needs gpu.nvidia and gpu.intel or gpu.amd";
        }
      ];
      hardware.nvidia = {
        powerManagement = {
          enable = true;
          finegrained = true;
        };
        prime = {
          offload = {
            enable = true;
            enableOffloadCmd = true;
          };
          nvidiaBusId = gpu.prime.nvidia;
          ${if gpu.amd then "amdgpuBusId" else "intelBusId"} = gpu.prime.igpu;
        };
      };
    })
  ];
}
