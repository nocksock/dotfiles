# Caddy reverse proxy for local development
#
# Studio apps get their routes at runtime from `just dev` over the admin API
# (127.0.0.1:2019; studio repo, dev/apps.json). A reload drops them; running
# helpers re-add theirs within 5s.
{ pkgs, lib, ... }: {
  services.caddy = {
    enable = true;
    # cloudflare DNS plugin: blade isn't publicly reachable, so the tailnet
    # wildcard needs DNS-01. hash: on a plugin/caddy bump set lib.fakeHash, rebuild,
    # paste the printed one.
    package = pkgs.caddy.withPlugins {
      plugins = [ "github.com/caddy-dns/cloudflare@v0.2.4" ];
      hash = "sha256-hEHgAG0F0ozHRAPuxEqLyTATBrE+pajeXDiSNwniorg=";
    };
    # *.blade.bleepbloop.dev → blade's tailnet IP (studio infra/terraform/dns.tf)
    virtualHosts."*.blade.bleepbloop.dev".extraConfig = ''
      tls {
        dns cloudflare {env.CLOUDFLARE_API_TOKEN}
      }
      respond "no dev app on this host (just dev ls)" 404
    '';
    # share-*.bleepbloop.dev ← cloudflared (`just dev <app> --share`, studio scripts/dev).
    # Cloudflare terminates public TLS; the tunnel skips verification, so the local CA does.
    virtualHosts."*.bleepbloop.dev".extraConfig = ''
      tls internal
      respond "not shared (just dev <app> --share)" 404
    '';
    virtualHosts."www.edeka.de.localhost".extraConfig = ''
      reverse_proxy localhost:4000
    '';
    virtualHosts."verbund.edeka.localhost".extraConfig = ''
      reverse_proxy localhost:4000
    '';
    virtualHosts."cms.edeka.localhost".extraConfig = ''
      reverse_proxy localhost:8001
    '';
  };

  # ⚠ caddy won't start without it: the cloudflare module rejects an empty token.
  # CLOUDFLARE_API_TOKEN=… (Zone.DNS:Edit on bleepbloop.dev); root-only, not in git.
  systemd.services.caddy.serviceConfig.EnvironmentFile = "/etc/caddy/cloudflare.env";

  networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ 443 ];

  # caddy's local CA (issues the *.localhost certs). Public cert, copied once from
  # /var/lib/caddy/.local/share/caddy/pki/authorities/local/root.crt.
  # ⚠ flakes see only git-tracked files: `git add` it, or this stays empty.
  security.pki.certificateFiles =
    lib.optional (builtins.pathExists ./caddy-local-root.crt) ./caddy-local-root.crt;
}
