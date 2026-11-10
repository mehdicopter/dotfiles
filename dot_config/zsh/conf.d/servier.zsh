# Servier-specific shell config (deployed only when company == "servier")

# Custom CA bundle (Zscaler trust store)
if [[ -f "$HOME/.local/share/ca-certificates/cacerts.crt" ]]; then
  export SSL_CERT_FILE="$HOME/.local/share/ca-certificates/cacerts.crt"
  export REQUESTS_CA_BUNDLE="$SSL_CERT_FILE"
  export NODE_EXTRA_CA_CERTS="$SSL_CERT_FILE"
fi

# Auto-inject Zscaler CA bundle into containers on `docker run`
docker() {
  if [[ "$1" == "run" && "$2" != "--help" && "$2" != "-h" && -n "$SSL_CERT_FILE" && -f "$SSL_CERT_FILE" ]]; then
    shift
    command docker run \
      -v "$SSL_CERT_FILE:/etc/ssl/certs/ca-certificates.crt:ro" \
      -e SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt \
      -e REQUESTS_CA_BUNDLE=/etc/ssl/certs/ca-certificates.crt \
      -e NODE_EXTRA_CA_CERTS=/etc/ssl/certs/ca-certificates.crt \
      "$@"
  else
    command docker "$@"
  fi
}

# Zscaler: show status, or turn it on/off
# Usage: zscaler [on|off|status]
zscaler() {
  local plists=(
    /Library/LaunchDaemons/com.zscaler.service.plist
    /Library/LaunchDaemons/com.zscaler.tunnel.plist
  )
  local active=false
  launchctl print system/com.zscaler.service &>/dev/null && active=true

  case "${1:-status}" in
    status)
      if $active; then
        print -P "%F{green}%B✓ Zscaler is active%b%f"
      else
        print -P "%F{red}%B✗ Zscaler is inactive%b%f"
      fi
      ;;
    on)
      if $active; then
        print -P "%F{yellow}Zscaler is already active%f"
        return 0
      fi
      sudo launchctl load $plists[1] && sudo launchctl load $plists[2] && \
        print -P "%F{green}%B✓ Zscaler enabled%b%f"
      ;;
    off)
      if ! $active; then
        print -P "%F{yellow}Zscaler is already inactive%f"
        return 0
      fi
      sudo launchctl unload $plists[1] && sudo launchctl unload $plists[2] && \
        print -P "%F{red}%B✗ Zscaler disabled%b%f"
      ;;
    *)
      print "Usage: zscaler [on|off|status]" >&2
      return 1
      ;;
  esac
}
