{ pkgs, ... }:

{
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
    silent = true;
  };

  # mise: own installer (curl https://mise.run | sh) + `mise self-update`; nixpkgs lags
  programs.fish.interactiveShellInit = ''
    test -x ~/.local/bin/mise; and ~/.local/bin/mise activate fish | source
  '';

  home.packages = with pkgs; [
    claude-code

    (python3.withPackages (ps: [ ps.pillow ]))
    uv # Venvs, deps, Python versions, pipx-style tools
    ruff # Linter + formatter

    gnumake

    # Git
    gh
    lazygit
    pre-commit
    gitleaks

    # Nix linters (pre-commit hook)
    nixfmt
    deadnix
    statix

    # Containers
    distrobox # Throwaway distros on docker
    distroshelf # Distrobox GUI
    dive # Image layers
    skopeo # Copy/inspect images between registries
    hadolint # Dockerfile linter

    # Kubernetes
    kubectl
    k9s
    kubernetes-helm
    kubectx # kubectx + kubens
    kind # Local clusters on docker

    # IaC
    terraform
    tflint
    terragrunt
    ansible

    # Security scanners
    trivy # Images, filesystems, IaC, SBOM
    grype # Vulns from SBOMs/images
    syft # SBOM generation
    semgrep # SAST
    checkov # IaC misconfigurations

    # Cloud
    awscli2
    azure-cli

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
    MISE_NODE_COMPILE = "false"; # Prebuilt node, NEVER compile
  };
}
