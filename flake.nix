{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    ci.url = "github:Lyndeno/ci";
    ci.inputs.nixpkgs.follows = "nixpkgs";
    sf-pro = {
      url = "https://devimages-cdn.apple.com/design/resources/download/SF-Pro.dmg";
      flake = false;
    };
    sf-compact = {
      url = "https://devimages-cdn.apple.com/design/resources/download/SF-Compact.dmg";
      flake = false;
    };
    sf-mono = {
      url = "https://devimages-cdn.apple.com/design/resources/download/SF-Mono.dmg";
      flake = false;
    };
    sf-arabic = {
      url = "https://devimages-cdn.apple.com/design/resources/download/SF-Arabic.dmg";
      flake = false;
    };
    sf-armenian = {
      url = "https://devimages-cdn.apple.com/design/resources/download/SF-Armenian.dmg";
      flake = false;
    };
    sf-georgian = {
      url = "https://devimages-cdn.apple.com/design/resources/download/SF-Georgian.dmg";
      flake = false;
    };
    sf-hebrew = {
      url = "https://devimages-cdn.apple.com/design/resources/download/SF-Hebrew.dmg";
      flake = false;
    };
    ny = {
      url = "https://devimages-cdn.apple.com/design/resources/download/NY.dmg";
      flake = false;
    };
  };

  outputs = inputs @ {
    self,
    ci,
    ...
  }: let
    systems = builtins.attrNames inputs.nixpkgs.legacyPackages;

    forEachSystem = inputs.nixpkgs.lib.genAttrs systems;

    fontDefs = [
      {
        name = "sf-pro";
        pkgName = "SFProFontsPackage.pkg";
        input = inputs.sf-pro;
      }
      {
        name = "sf-compact";
        pkgName = "SFCompactFontsPackage.pkg";
        input = inputs.sf-compact;
      }
      {
        name = "sf-mono";
        pkgName = "SF Mono Fonts.pkg";
        input = inputs.sf-mono;
      }
      {
        name = "sf-arabic";
        pkgName = "SF Arabic Fonts.pkg";
        input = inputs.sf-arabic;
      }
      {
        name = "sf-armenian";
        pkgName = "SF Armenian Fonts.pkg";
        input = inputs.sf-armenian;
      }
      {
        name = "sf-georgian";
        pkgName = "SF Georgian Fonts.pkg";
        input = inputs.sf-georgian;
      }
      {
        name = "sf-hebrew";
        pkgName = "SF Hebrew Fonts.pkg";
        input = inputs.sf-hebrew;
      }
      {
        name = "ny";
        pkgName = "NY Fonts.pkg";
        input = inputs.ny;
      }
    ];

    lock = builtins.fromJSON (builtins.readFile ./fonts.lock.json);

    # Returns { top = families and per-input joins; fonts = per-font packages; }.
    makeFontPackages = pkgs: let
      inherit (inputs.nixpkgs) lib;

      join = name: paths: fontFamily:
        pkgs.symlinkJoin {
          inherit name paths;
          passthru = lib.optionalAttrs (fontFamily != null) {inherit fontFamily;};
          postBuild = ''
            rm -rf "$out/nix-support"
            mkdir "$out/nix-support"
            for f in "$out/share/fonts/opentype/"* "$out/share/fonts/truetype/"*; do
              [ -e "$f" ] && echo "file font $(readlink -f "$f")" >> "$out/nix-support/hydra-build-products"
            done
          '';
        };

      nerdName = family: "${lib.replaceStrings [" "] [""] family} Nerd Font";

      perInput = f: let
        families =
          lib.mapAttrs (familySlug: fam: let
            fonts = lib.mapAttrs (slug: font:
              pkgs.callPackage ./font.nix {
                inherit (f) pkgName;
                inherit (font) file hash;
                name = slug;
                src = f.input;
              })
            fam.fonts;
            nerdFonts = lib.mapAttrs' (slug: font:
              lib.nameValuePair "${slug}-nerd" (pkgs.callPackage ./nerdFont.nix {inherit font;}))
            fonts;
          in {
            fonts = fonts // nerdFonts;
            plain = join familySlug (lib.attrValues fonts) fam.family;
            nerd = join "${familySlug}-nerd" (lib.attrValues nerdFonts) (nerdName fam.family);
          })
          (lock.${f.name} or {});
        plainFamilies = lib.mapAttrs (_: fam: fam.plain) families;
        nerdFamilies = lib.mapAttrs' (slug: fam: lib.nameValuePair "${slug}-nerd" fam.nerd) families;
      in {
        # An input with a single family of the same name (sf-mono) needs no join.
        top =
          {
            ${f.name} = join f.name (lib.attrValues plainFamilies) null;
            "${f.name}-nerd" = join "${f.name}-nerd" (lib.attrValues nerdFamilies) null;
          }
          // plainFamilies
          // nerdFamilies;
        fonts = lib.concatMapAttrs (_: fam: fam.fonts) families;
      };

      all = map perInput fontDefs;
    in {
      top = lib.mergeAttrsList (map (x: x.top) all);
      fonts = lib.mergeAttrsList (map (x: x.fonts) all);
    };
  in {
    overlays.default = final: _prev: let
      p = makeFontPackages final;
    in
      p.top // {apple-fonts = p.fonts;};

    packages = forEachSystem (
      system: let
        pkgs = inputs.nixpkgs.legacyPackages.${system};
        p = makeFontPackages pkgs;
      in
        pkgs.lib.throwIf (builtins.attrNames (builtins.intersectAttrs p.top p.fonts) != [])
        "per-font package names collide with family package names"
        (p.top // p.fonts)
        // {
          fonts-lock = pkgs.callPackage ./fontLock.nix {inherit fontDefs;};
          hydra-spec = ci.lib.mkHydraSpec {
            inherit pkgs;
            owner = "Lyndeno";
            repo = "apple-fonts.nix";
          };
          mergify = ci.lib.mkMergifyConfig {
            inherit pkgs;
            projectName = "apple-fonts";
            checks = self.hydraJobs;
          };
        }
    );
    checks = forEachSystem (
      system: let
        pkgs = inputs.nixpkgs.legacyPackages.${system};
      in
        # All packages except individual fonts become checks; Hydra still builds
        # every font as a dependency of its family. The ci-specific entries
        # override the package versions with proper check derivations.
        builtins.removeAttrs self.packages.${system} (builtins.attrNames (makeFontPackages pkgs).fonts)
        // {
          hydra-spec = ci.lib.mkHydraCheck {
            inherit pkgs;
            specPackage = self.packages.${system}.hydra-spec;
            specFile = ./.hydra/spec.json;
          };
          mergify-check = ci.lib.mkMergifyCheck {
            inherit pkgs;
            mergifyPackage = self.packages.${system}.mergify;
            mergifyFile = ./.mergify.yml;
          };
          fonts-lock-check = pkgs.runCommand "fonts-lock-check" {} ''
            if ! ${pkgs.diffutils}/bin/diff -q ${self.packages.${system}.fonts-lock} ${./fonts.lock.json}; then
              echo "fonts.lock.json is out of date, run:"
              echo "  nix build .#fonts-lock && install -m644 result fonts.lock.json"
              exit 1
            fi
            touch $out
          '';
        }
    );

    hydraJobs = {
      inherit (self.checks) x86_64-linux aarch64-linux;
    };
  };
}
