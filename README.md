# San Francisco Fonts

> [!Note]
> The fonts are sourced directly from Apple, via [apple.com](https://apple.com).
> Add this flake as a font package, then configure your programs to use it.

>[!Tip]
> Packages are also provided that automatically patch the fonts with the [nerd font patcher](https://github.com/ryanoasis/nerd-fonts). This provides a font that includes the most common symbols, suitable for use in the terminal, statusbars, etc.

## OVERLAY

An overlay is provided under `overlays.default`, allowing you to add the font packages to your own nixpkgs instance:

```nix
nixpkgs.overlays = [ apple-fonts.overlays.default ];

# Packages are then available as pkgs attributes:
# pkgs.sf-pro, pkgs.sf-mono-nerd, pkgs.ny, etc.
```

## PACKAGES

Each font family is its own package, so you only build what you use:

- `sf-pro-display`, `sf-pro-text`, `sf-pro-rounded`, `new-york-small`, `sf-mono`, ...
- Variable TrueType families are suffixed with `-variable`, e.g. `sf-pro-variable`.
- Append `-nerd` for the nerd font patched variant, e.g. `sf-pro-display-nerd`.
- `passthru.fontFamily` holds the fontconfig family name, e.g. `pkgs.sf-pro-display-nerd.fontFamily` is `"SFProDisplay Nerd Font"`.

The original per-DMG packages (`sf-pro`, `sf-pro-nerd`, `ny`, ...) are still provided and combine all of their families.

Individual fonts are packages too (under `pkgs.apple-fonts` with the overlay), e.g. `sf-pro-display-bold-nerd`.

The available families and fonts are listed in `fonts.lock.json`. After updating the font inputs, regenerate it with:

```sh
nix build .#fonts-lock && install -m644 result fonts.lock.json
```

## CONFIGURATION EXAMPLE

```nix
{
  description = "Configuration Demonstration";
  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

  # San Francisco Fonts | Apple Fonts
  inputs.apple-fonts.url= "github:Lyndeno/apple-fonts.nix";

  outputs = { self, nixpkgs, apple-fonts.nix }: {
    nixosConfigurations = {
      # NOTE: change "host" to your system's hostname
      host = nixpkgs.lib.nixosSystem {
        modules = [
          ./configuration.nix

        ];
      };
    };
  };
}
```

## USAGE EXAMPLE
### via [stylix](https://stylix.danth.me/):

```nix
stylix.fonts = {
    serif = {
        package = inputs.apple-fonts.packages.${pkgs.system}.sf-pro-nerd;
        name = "SFProDisplay Nerd Font";
    };
};
```

>[!Important]
> Stylix needs to be enabled and imported as well.
Leading to a full example looking more like:

```nix
{
  description = "Configuration Demonstration";
  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

  # San Francisco Fonts | Apple Fonts
  inputs.apple-fonts.url= "github:Lyndeno/apple-fonts.nix";
  inputs.apple-fonts.inputs.nixpkgs.follows = "nixpkgs";

  # Stylix
  inputs.stylix.url = "github:danth/stylix";
  inputs.stylix.inputs.nixpkgs.follows = "nixpkgs";

  outputs = { self, nixpkgs, apple-fonts, stylix }: {
    nixosConfigurations = {
      # NOTE: change "host" to your system's hostname
      host = nixpkgs.lib.nixosSystem {
        modules = [
          ./configuration.nix
          stylix.nixosModules.stylix
        ];
      };
    };
  };
}
```
