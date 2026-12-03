{ pkgs, ... }:

{
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
    silent = true;
  };

  # Tool versions per project (node, go…), activated in fish; prebuilt binaries run through nix-ld
  programs.mise = {
    enable = true;
    enableFishIntegration = true;
  };

  home.packages = with pkgs; [
    claude-code

    (python3.withPackages (ps: [ ps.pillow ]))
    uv # VENVs, dependencies, other Python versions, pipx-style tools
    ruff # Linter + Formatter

    gnumake

    # Git
    gh
    lazygit
    pre-commit
    gitleaks

    # Nix linters (Repo Pre-Commit hook)
    nixfmt
    deadnix
    statix

    # Containers
    podman-compose
    distrobox # throwaway distros (debian, arch, fedora) on podman
    distroshelf # distrobox GUI
    dive # Image layers
    skopeo # Copy/Inspect images between registries
    hadolint # Dockerfile linter

    # Kubernetes
    kubectl
    k9s
    kubernetes-helm
    kubectx # kubectx + kubens
    kind # Local clusters on podman

    # IaC
    terraform
    tflint
    ansible

    # Security scanners
    trivy # Images, FileSystems, IaC, SBOM
    grype # Vulnerabilities from SBOMs/Images
    syft # SBOM generation
    semgrep # SAST
    checkov # IaC misconfigurations

    # Cloud
    awscli2

    # Utilities
    yq-go
    xh # HTTP client (httpie-like)
    dnsutils # dig, nslookup
    openssl
    nmap
    age
    sops
    ffmpeg
  ];

  home.sessionVariables = {
    UV_PYTHON_PREFERENCE = "only-managed";
    KIND_EXPERIMENTAL_PROVIDER = "podman";
    MISE_NODE_COMPILE = "false"; # download prebuilt node, never build it from source
  };
}
