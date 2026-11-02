{
  description = "NixOS configuration with Nix Flakes for reproducible builds";

  inputs = {
    # NixOS 26.05 stable
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

    # NixOS unstable for bleeding-edge packages
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    # Home Manager release-26.05
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # LLM coding agents (claude-code, gemini-cli, codex, etc.)
    # Auto-updated daily with binary cache from Numtide
    llm-agents = {
      url = "github:numtide/llm-agents.nix";
    };

    # Claude Desktop (official Linux beta, repackaged from Anthropic's .deb)
    claude-desktop = {
      url = "github:poeck/claude-desktop-nix-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Terminal agent multiplexer
    tam.url = "github:ComeBertrand/tam";

    # Zen browser with hardened Home Manager module
    # Follows nixpkgs-unstable for libgbm (not in 25.11 stable)
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
      inputs.home-manager.follows = "home-manager";
    };

    # Nix-packaged Firefox add-ons (for Zen extensions)
    firefox-addons = {
      url = "gitlab:rycee/nur-expressions?dir=pkgs/firefox-addons";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    # Optional work-specific module (override with --override-input nix-work)
    nix-work = {
      url = "path:./nix-work";
      flake = false;
    };
  };

  outputs = inputs@{ self, nixpkgs, nixpkgs-unstable, home-manager, llm-agents, tam, ... }:
    let
      system = "x86_64-linux";

      # Unstable packages with allowUnfree
      pkgs-unstable = import nixpkgs-unstable {
        inherit system;
        config = {
          allowUnfree = true;
        };
      };

      # LLM agent packages from Numtide
      llmPkgs = llm-agents.packages.${system};

      # Tam agent multiplexer
      tamPkg = tam.packages.${system}.default;

      # Work-specific module (defaults to ./nix-work; override input for external)
      nixWorkPath =
        if builtins.isPath inputs."nix-work"
        then inputs."nix-work"
        else inputs."nix-work".outPath;
      nixWorkModule = nixWorkPath + "/default.nix";
    in
    {
      nixosConfigurations.wiremind = nixpkgs.lib.nixosSystem {
        inherit system;

        specialArgs = {
          inherit inputs pkgs-unstable llmPkgs tamPkg;
        };

        modules = [
          # Main configuration
          ./configuration.nix
          nixWorkModule

          # Claude Desktop (enabled via programs.claude-desktop in configuration.nix)
          inputs.claude-desktop.nixosModules.default

          # Home Manager module
          home-manager.nixosModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            # Forward flake inputs to HM modules (needed by sources/zen.nix)
            home-manager.extraSpecialArgs = { inherit inputs; };
          }
        ];
      };
    };
}
