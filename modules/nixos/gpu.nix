# GPU drivers, switched by `gpu` in host.nix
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
    # Video decode: integrated GPU FIRST (less power)
    (lib.mkIf (gpu.intel || gpu.amd || gpu.nvidia) {
      environment.sessionVariables.LIBVA_DRIVER_NAME =
        if gpu.intel then
          "iHD"
        else if gpu.amd then
          "radeonsi"
        else
          "nvidia";
    })

    # Open kernel module: RTX 20xx (Turing)+; older cards need false
    (lib.mkIf gpu.nvidia { hardware.nvidia.open = lib.mkDefault true; })

    # PRIME offload: iGPU draws desktop, NVIDIA off when idle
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
