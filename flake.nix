{
  description = "InvenTree flake for NixOS";

  inputs = {
    nixpkgs.url = "nixpkgs/nixos-25.11";

    flake-parts.url = "github:hercules-ci/flake-parts";

    extra-container = {
      url = "github:erikarvstedt/extra-container";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    pyproject-nix = {
      url = "github:pyproject-nix/pyproject.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    uv2nix = {
      url = "github:pyproject-nix/uv2nix";
      inputs.pyproject-nix.follows = "pyproject-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    pyproject-build-systems = {
      url = "github:pyproject-nix/build-system-pkgs";
      inputs.pyproject-nix.follows = "pyproject-nix";
      inputs.uv2nix.follows = "uv2nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs @ {
    self,
    pyproject-nix,
    uv2nix,
    pyproject-build-systems,
    ...
  }:
    inputs.flake-parts.lib.mkFlake {inherit inputs;} {
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];
      perSystem = {
        self',
        pkgs,
        system,
        lib,
        ...
      }: (let
        python = pkgs.python313;

        workspace = uv2nix.lib.workspace.loadWorkspace {workspaceRoot = ./.;};
        hacks = pkgs.callPackage pyproject-nix.build.hacks {};

        overlay = workspace.mkPyprojectOverlay {
          sourcePreference = "wheel";
        };

        pyprojectOverrides = final: prev: {
          weasyprint = hacks.nixpkgsPrebuilt {
            from = python.pkgs.weasyprint;
          };

          # binaryornot = hacks.nixpkgsPrebuilt {
          #   from = python.pkgs.binaryornot;
          # };

          django-allauth = prev.django-allauth.overrideAttrs (old: {
            nativeBuildInputs =
              (old.nativeBuildInputs or [])
              ++ [
                prev.setuptools
                prev.wheel
              ];
          });

          django-mailbox = prev.django-mailbox.overrideAttrs (old: {
            nativeBuildInputs =
              (old.nativeBuildInputs or [])
              ++ [
                prev.setuptools
                prev.wheel
              ];
          });

          django-xforwardedfor-middleware = prev.django-xforwardedfor-middleware.overrideAttrs (old: {
            nativeBuildInputs =
              (old.nativeBuildInputs or [])
              ++ [
                prev.setuptools
                prev.wheel
              ];
          });

          dj-rest-auth = prev.dj-rest-auth.overrideAttrs (old: {
            nativeBuildInputs =
              (old.nativeBuildInputs or [])
              ++ [
                prev.setuptools
                prev.wheel
              ];
          });

          odfpy = prev.odfpy.overrideAttrs (old: {
            nativeBuildInputs =
              (old.nativeBuildInputs or [])
              ++ [
                prev.setuptools
                prev.wheel
              ];
          });

          sgmllib3k = prev.sgmllib3k.overrideAttrs (old: {
            nativeBuildInputs =
              (old.nativeBuildInputs or [])
              ++ [
                prev.setuptools
                prev.wheel
              ];
          });

          coreschema = prev.coreschema.overrideAttrs (old: {
            nativeBuildInputs =
              (old.nativeBuildInputs or [])
              ++ [
                prev.setuptools
                prev.wheel
              ];
          });

          packbits = prev.packbits.overrideAttrs (old: {
            nativeBuildInputs =
              (old.nativeBuildInputs or [])
              ++ [
                prev.setuptools
                prev.wheel
              ];
          });

          brother-ql-inventree = prev.brother-ql-inventree.overrideAttrs (old: {
            nativeBuildInputs =
              (old.nativeBuildInputs or [])
              ++ [
                prev.setuptools
                prev.wheel
              ];
          });

          inventree-brother-plugin = prev.inventree-brother-plugin.overrideAttrs (old: {
            nativeBuildInputs =
              (old.nativeBuildInputs or [])
              ++ [
                prev.setuptools
                prev.wheel
              ];
          });

          mariadb = prev.mariadb.overrideAttrs (old: {
            nativeBuildInputs =
              (old.nativeBuildInputs or [])
              ++ [
                pkgs.libmysqlclient.dev
                prev.setuptools
                prev.wheel
              ];
            buildInputs =
              (old.buildInputs or [])
              ++ [
                pkgs.libmysqlclient
              ];
          });

          mysqlclient = prev.mysqlclient.overrideAttrs (old: {
            nativeBuildInputs =
              (old.nativeBuildInputs or [])
              ++ [
                pkgs.libmysqlclient.dev
                pkgs.pkg-config
                prev.setuptools
                prev.wheel
              ];
            buildInputs =
              (old.buildInputs or [])
              ++ [
                pkgs.libmysqlclient
              ];
          });

          python-ldap = prev.python-ldap.overrideAttrs (old: {
            nativeBuildInputs =
              (old.nativeBuildInputs or [])
              ++ [
                pkgs.openldap.dev
                pkgs.cyrus_sasl.dev
                pkgs.pkg-config
                prev.setuptools
                prev.wheel
              ];
            buildInputs =
              (old.buildInputs or [])
              ++ [
                pkgs.openldap
                pkgs.cyrus_sasl
              ];
            postPatch =
              old.postPatch or ""
              + ''
                substituteInPlace setup.cfg --replace 'optimize = 1' 'optimize = 0'
              '';
          });

          invoke = prev.invoke.overrideAttrs (old: {
            nativeBuildInputs =
              (old.nativeBuildInputs or [])
              ++ [
                prev.setuptools
                prev.wheel
              ];
          });

          xmlsec = prev.xmlsec.overrideAttrs (old: {
            CFLAGS = "-Wno-error=incompatible-pointer-types";
            nativeBuildInputs =
              (old.nativeBuildInputs or [])
              ++ [
                pkgs.pkg-config
                pkgs.xmlsec.dev
                pkgs.libtool
                prev.pkgconfig
                prev.setuptools
                prev.wheel
              ];
            buildInputs =
              (old.buildInputs or [])
              ++ [
                pkgs.xmlsec
                pkgs.libxslt
                pkgs.libxml2
              ];
            propagatedBuildInputs = (old.propagatedBuildInputs or []) ++ [final.lxml];
          });
        };

        pythonSet =
          (pkgs.callPackage pyproject-nix.build.packages {
            inherit python;
          }).overrideScope
          (
            lib.composeManyExtensions [
              pyproject-build-systems.overlays.default
              overlay
              pyprojectOverrides
            ]
          );

        pythonEnv = pythonSet.mkVirtualEnv "inventree-python" workspace.deps.default;

        updatePyproject =
          pkgs.writeScriptBin "update-pyproject"
          # nu
          ''
            #!${lib.getExe pkgs.nushell}

            rm -f pyproject.toml uv.lock

            echo "Generating new uv files"
            uv init
            (uv add
              -r ($env.INVENTREE_SRC_DIR)/src/backend/requirements.txt
              -r ($env.INVENTREE_SRC_DIR)/contrib/container/requirements.txt
              pip
              inventree-dymo-plugin
              inventree-adv-sheet-label
              inventree-brother-plugin@git+https://github.com/7h0ma5/inventree-brother-plugin@main
              # Waiting for 2.3.0 to fix https://github.com/pyinvoke/invoke/issues/1011
              invoke@git+https://github.com/pyinvoke/invoke
            )

            # https://stackoverflow.com/a/72547402
            echo "Adding setuptools workaround to pyproject"
            open pyproject.toml | upsert tool.setuptools.py-modules [] | save -f pyproject.toml

            rm -f main.py .python-version
          '';
      in {
        _module.args.pkgs = import inputs.nixpkgs {
          inherit system;
          overlays = [inputs.self.overlays.default];
        };

        formatter = pkgs.alejandra;

        packages = {
          inherit updatePyproject pythonEnv;
          inherit (pkgs.inventree) source frontend;
        };

        packages.container = inputs.extra-container.lib.buildContainers {
          inherit system;

          nixpkgs = inputs.nixpkgs;

          config = {
            containers.inventree = {
              privateNetwork = true;
              hostAddress = "10.250.1.1";
              localAddress = "10.250.1.2";
              bindMounts."/var/lib" = {
                mountPoint = "/var/lib";
                hostPath = "/tmp/inventree-container";
                isReadOnly = false;
              };

              timeoutStartSec = "10min";

              extraFlags = [
                "--notify-ready=no"
              ];

              config = {config, ...}: {
                imports = [
                  self.nixosModules.default
                ];

                networking.firewall.allowedTCPPorts = [80 443];

                services.inventree = {
                  enable = true;
                  postgres.enable = true;
                  cache.enable = true;
                  allowedHosts = ["*"];
                  bindIp = "10.250.1.2";
                  siteUrl = "https://10.250.1.2";
                };

                services.caddy = {
                  enable = true;
                  virtualHosts = {
                    "10.250.1.2" = {
                      extraConfig = "
                        import ${config.services.inventree.caddyConfig}
                      ";
                    };
                  };
                };
              };
            };
          };
        };

        devShells = rec {
          uv = pkgs.mkShell {
            packages = [
              pkgs.uv
              self'.packages.updatePyproject
            ];
            env = {
              UV_NO_SYNC = "1";
              UV_PYTHON = python.interpreter;
              UV_PYTHON_DOWNLOADS = "never";
              INVENTREE_SRC_DIR = pkgs.inventree.source;
            };

            shellHook = ''
              # Undo dependency propagation by nixpkgs.
              unset PYTHONPATH
            '';
          };
          default = uv;
        };
      });

      flake.overlays.default = (
        final: prev: {
          inventree = final.lib.makeScope final.newScope (_self: {
            pythonEnv = self.packages.${prev.pkgs.stdenv.hostPlatform.system}.pythonEnv;
            source = _self.callPackage ./pkgs/source.nix {};
            frontend = _self.callPackage ./pkgs/frontend.nix {};
          });
        }
      );

      flake.nixosModules.default = import ./module.nix {inherit self;};
      flake.nixosModule = self.nixosModules.default;
    };
}
