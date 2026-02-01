{self}: {
  lib,
  pkgs,
  config,
  ...
}:
with lib; let
  cfg = config.services.inventree;
in {
  options.services.inventree = {
    enable = mkEnableOption "InvenTree service";

    cache = {
      enable = mkEnableOption "InvenTree cache with Redis";
    };

    postgres = {
      enable = mkEnableOption "Use a postgres database";
    };

    bindIp = mkOption {
      type = types.str;
      default = "127.0.0.1";
      example = "0.0.0.0";
      description = lib.mdDoc ''
        The IP address the server will bind to.
      '';
    };

    bindPort = mkOption {
      type = types.int;
      default = 8000;
      description = lib.mdDoc ''
        The port the server will bind to.
      '';
    };

    siteUrl = mkOption {
      type = types.str;
      default = "";
      example = "https://inventree.example.com";
      description = lib.mdDoc ''
        The base URL for the InvenTree server.
      '';
    };

    allowedHosts = mkOption {
      type = types.listOf types.str;
      default = [];
      example = ["*"];
      description = lib.mdDoc ''
        List of allowed hosts used to connect to the server.
      '';
    };

    trustedOrigins = mkOption {
      type = types.listOf types.str;
      default = [];
      example = ["https://*"];
    };

    serverStartTimeout = mkOption {
      type = types.str;
      default = "10min";
      description = lib.mdDoc ''
        TimeoutStartSec for the server systemd service.
      '';
    };

    serverStopTimeout = mkOption {
      type = types.str;
      default = "5min";
      description = lib.mdDoc ''
        TimeoutStopSec for the server systemd service.
      '';
    };

    config = mkOption {
      default =
        {
          site_url = cfg.siteUrl;
          use_x_forwarded_host = true;
          use_x_forwarded_port = true;
          use_x_forwarded_proto = true;
          login_default_protocol = "https";
          plugins_enabled = true;
          plugin_noinstall = true;
          allowed_hosts = cfg.allowedHosts;
          trusted_origins = cfg.trustedOrigins;
          cache = {
            enabled = cfg.cache.enable;
            host = "localhost";
            port = 6379;
          };
          database =
            if cfg.postgres.enable
            then {
              ENGINE = "postgresql";
              HOST = "/run/postgresql";
              NAME = "inventree";
              USER = "inventree";
            }
            else {};
          social_backends = [
            "openid_connect"
          ];
          social_providers.openid_connect = {
            "VERIFIED_EMAIL" = true;
          };
        }
        // cfg.extraConfig;
    };

    extraConfig = mkOption {
      type = types.attrs;
      default = {};
      description = lib.mdDoc ''
        Config options, see https://docs.inventree.org/en/stable/start/config/
        for details
      '';
    };

    caddyConfig = mkOption {
      type = types.package;
    };
  };

  config = mkIf cfg.enable (let
    configFile = pkgs.writeText "config.yaml" (builtins.toJSON cfg.config);
    inventree = pkgs.inventree;
    serverBind = "${cfg.bindIp}:${toString cfg.bindPort}";

    serviceDefaults = {
      ConfigurationDirectory = "inventree";
      RuntimeDirectory = "inventree";
      StateDirectory = ["inventree" "inventree/media" "inventree/backup" "inventree/static"];
      DynamicUser = true;
      User = "inventree";
    };

    envDefaults = {
      INVENTREE_PKG_INSTALLER = "PKG";
      INVENTREE_CONFIG_FILE = "%E/inventree/config.yaml";
      INVENTREE_PLUGIN_FILE = "%E/inventree/plugins.txt";
      INVENTREE_SECRET_KEY_FILE = "%E/inventree/secret_key.text";
      INVENTREE_OIDC_PRIVATE_KEY_FILE = "%E/inventree/oidc.key";
      INVENTREE_STATIC_ROOT = "%S/inventree/static";
      INVENTREE_MEDIA_ROOT = "%S/inventree/media";
      INVENTREE_BACKUP_DIR = "%S/inventree/backup";
    };

    mkParams = prefix: name: value:
      if isList value
      then map (v: [prefix "${name}=${v}"]) value
      else [[prefix "${name}=${toString value}"]];

    systemdParams = concatStringsSep " " (flatten (
      concatMap (x: x) (mapAttrsToList (mkParams "-p") serviceDefaults)
    ));

    toBashEnv = replaceStrings ["%S/inventree" "%E/inventree"] ["\${STATE_DIRECTORY%%:*}" "\${CONFIGURATION_DIRECTORY%%:*}"];

    envExports = concatStringsSep "\n" (
      mapAttrsToList (name: value: "export ${name}=\"${toBashEnv value}\"") envDefaults
    );

    dbEngine = cfg.config.database.engine or null;
    dbServices = lib.optionals (dbEngine == "postgresql") ["postgresql.target"];

    inventreeManage = pkgs.writeShellApplication {
      name = "inventree-manage";
      runtimeInputs = [inventree.pythonEnv inventree.source pkgs.bash];
      text = ''
        ${envExports}
        python manage.py "$@"
      '';
    };

    inventreeInvoke = pkgs.writeShellApplication {
      name = "inventree-invoke";
      runtimeInputs = [inventree.pythonEnv inventree.source pkgs.bash];
      text = ''
        ${envExports}
        invoke "$@"
      '';
    };
  in {
    nixpkgs.overlays = [self.overlays.default];

    services.postgresql = lib.mkIf cfg.postgres.enable {
      enable = true;
      ensureDatabases = ["inventree"];
      ensureUsers = [
        {
          name = "inventree";
          ensureDBOwnership = true;
        }
      ];
    };

    services.redis.servers.inventree = lib.mkIf cfg.cache.enable {
      enable = true;
      port = 6379;
    };

    environment.systemPackages = [
      (
        pkgs.writeShellScriptBin "inventree-invoke" ''
          systemd-run -GPqr ${systemdParams} --working-directory=${inventree.source} ${lib.getExe inventreeInvoke} "$@"
        ''
      )
      (
        pkgs.writeShellScriptBin "inventree-manage" ''
          systemd-run -GPqr ${systemdParams} --working-directory=${inventree.source}/src/backend/InvenTree ${lib.getExe inventreeManage} "$@"
        ''
      )
    ];

    systemd.services.inventree-setup = {
      description = "InvenTree setup";
      after = dbServices;
      requires = dbServices;
      before = ["inventree-server.service"];
      environment = envDefaults;
      serviceConfig =
        serviceDefaults
        // {
          Type = "oneshot";
          TimeoutStartSec = cfg.serverStartTimeout;
          TimeoutStopSec = cfg.serverStopTimeout;
          Restart = "on-failure";
          RestartSec = "10s";
          WorkingDirectory = pkgs.inventree.source;
          ExecStart = lib.getExe (pkgs.writeShellApplication {
            name = "inventree-setup";
            runtimeInputs = [inventree.pythonEnv inventree.source pkgs.bash];
            text = ''
              echo "Creating config file"
              cp ${configFile} "$INVENTREE_CONFIG_FILE"
              chmod u+w "$INVENTREE_CONFIG_FILE"

              invoke migrate
              invoke static
            '';
          });
          RemainAfterExit = true;
        };
    };

    systemd.services.inventree-server = {
      description = "InvenTree service";
      wantedBy = ["multi-user.target"];
      requires = ["inventree-setup.service"];
      after = ["inventree-setup.service"] ++ dbServices;
      environment = envDefaults;
      serviceConfig =
        serviceDefaults
        // {
          Restart = "on-failure";
          RestartSec = "5s";
          WorkingDirectory = "${inventree.source}/src/backend/InvenTree";
          ExecStart = lib.getExe (pkgs.writeShellApplication {
            name = "inventree-server";
            runtimeInputs = [inventree.pythonEnv inventree.source];
            text = ''
              gunicorn -c gunicorn.conf.py -b ${serverBind} InvenTree.wsgi "$@"
            '';
          });
        };
    };

    systemd.services.inventree-worker = {
      description = "InvenTree background worker";
      wantedBy = ["multi-user.target"];
      after = ["inventree-setup.service"] ++ dbServices;
      requires = ["inventree-setup.service"] ++ dbServices;
      environment = envDefaults;
      serviceConfig =
        serviceDefaults
        // {
          WorkingDirectory = "${inventree.source}/src/backend/InvenTree";
          Restart = "on-failure";
          RestartSec = "5s";
          ExecStart = lib.getExe (pkgs.writeShellApplication {
            name = "inventree-worker";
            runtimeInputs = [inventree.pythonEnv inventree.source];
            text = ''
              python manage.py qcluster
            '';
          });
        };
    };

    services.inventree.caddyConfig = let
      corsHeaders =
        pkgs.writeText "inventree-cors-headers"
        # caddy
        ''
          header Allow GET,HEAD,OPTIONS
          header Access-Control-Allow-Origin *
          header Access-Control-Allow-Methods GET,HEAD,OPTIONS
          header Access-Control-Allow-Headers Authorization,Content-Type,User-Agent

          @cors_preflight{args[0]} method OPTIONS

          handle @cors_preflight{args[0]} {
            respond "" 204
          }
        '';
    in
      pkgs.writeText "inventree.caddy"
      # caddy
      ''
        encode gzip

        request_body {
          max_size 100MB
        }

        # Handle static request files
        handle_path /static/* {
          import ${corsHeaders} static

          route {
            root * /var/lib/inventree/static
            file_server {
              pass_thru
            }

            root * ${pkgs.inventree.frontend}
            file_server
          }
        }

        # Handle media request files
        handle_path /media/* {
          import ${corsHeaders} static

          root * /var/lib/inventree/media
          file_server

          # Force download of media files (for security)
          # Comment out this line if you do not want to force download
          header Content-Disposition attachment

          # Authentication is handled by the forward_auth directive
          # This is required to ensure that media files are only accessible to authenticated users
          forward_auth ${cfg.bindIp}:${toString cfg.bindPort} {
            uri /auth/
          }
        }

        # All other requests are proxied to the InvenTree server
        reverse_proxy ${cfg.bindIp}:${toString cfg.bindPort}
      '';
  });
}
