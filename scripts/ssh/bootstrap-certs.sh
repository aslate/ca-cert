#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

CA_DIR="$HOME/.ssh/ca"
CA_KEY="$CA_DIR/ssh_ca"
CA_PUB="${CA_KEY}.pub"
STATE_DIR="$REPO_ROOT/state"
ENV_FILE="$STATE_DIR/ssh-bootstrap.env"

mkdir -p "$STATE_DIR"
touch "$ENV_FILE"
chmod 600 "$ENV_FILE"

run_id="$(date -u +%Y%m%dT%H%M%SZ)"
run_prefix="SSH_BOOTSTRAP_${run_id}"
device_index=1
SKIP_CA="no"
REUSE_CA="no"

usage() {
  cat <<EOF
Usage: bootstrap-certs.sh [--skip-ca] [--reuse-ca]

  --skip-ca    Skip the CA prompt and creation step. The existing CA key
               must already be present at $CA_KEY.
  --reuse-ca   Reuse an existing CA key without prompting. This requires the
               CA key to already exist at $CA_KEY.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --skip-ca)
      SKIP_CA="yes"
      shift
      ;;
    --reuse-ca)
      REUSE_CA="yes"
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "[!] Unknown option: $1"
      usage
      exit 1
      ;;
  esac
done

write_env_kv() {
  local key="$1"
  local value="$2"
  printf '%s=%q\n' "$key" "$value" >> "$ENV_FILE"
}

backup_existing_keypair() {
  local key_path="$1"
  local backup_prefix="${key_path}.${run_id}"

  if [[ -f "$key_path" ]]; then
    mv "$key_path" "${backup_prefix}"
  fi

  if [[ -f "${key_path}.pub" ]]; then
    mv "${key_path}.pub" "${backup_prefix}.pub"
  fi

  if [[ -f "${key_path}-cert.pub" ]]; then
    mv "${key_path}-cert.pub" "${backup_prefix}-cert.pub"
  fi
}

prompt() {
  local __var="$1"
  local message="$2"
  local default="${3:-}"
  local input

  if [[ -n "$default" ]]; then
    read -r -p "$message [$default]: " input
    printf -v "$__var" '%s' "${input:-$default}"
  else
    while true; do
      read -r -p "$message: " input
      [[ -n "$input" ]] && break
    done
    printf -v "$__var" '%s' "$input"
  fi
}

yes_no() {
  local __var="$1"
  local message="$2"
  local default="${3:-y}"
  local suffix="[y/N]"
  local input

  if [[ "$default" == "y" ]]; then
    suffix="[Y/n]"
  fi

  while true; do
    read -r -p "$message $suffix: " input
    input="${input:-$default}"
    case "$input" in
      y|Y|yes|YES)
        printf -v "$__var" '%s' "yes"
        return 0
        ;;
      n|N|no|NO)
        printf -v "$__var" '%s' "no"
        return 0
        ;;
    esac
  done
}

default_device_name() {
  local configured_device
  configured_device="$(
    (grep -Eo 'id_ed25519_laptop-[^[:space:]]+' "$REPO_ROOT/ssh/config" 2>/dev/null \
      | head -n1 \
      | sed 's/^id_ed25519_//') || true
  )"

  if [[ -n "$configured_device" ]]; then
    printf '%s' "$configured_device"
  else
    printf '%s' "laptop-fedora"
  fi
}

default_role_for_device() {
  local device="$1"
  case "$device" in
    phone)
      printf '%s' "user"
      ;;
    opnsense)
      printf '%s' "admin"
      ;;
    *)
      printf '%s' "user"
      ;;
  esac
}

default_validity_for_role() {
  local role="$1"
  case "$role" in
    admin)
      printf '%s' "+1d"
      ;;
    *)
      printf '%s' "+7d"
      ;;
  esac
}

default_host_for_device() {
  local device="$1"
  local role="$2"
  case "$device" in
    opnsense)
      printf '%s' "root@192.168.1.1"
      ;;
    phone)
      printf '%s' "aslate@phone"
      ;;
    *)
      printf 'aslate@%s' "$device"
      ;;
  esac
}

print_command_block() {
  local key_path="$1"
  local role="$2"
  local validity="$3"
  local host_target="$4"

  cat <<EOF
  # Run on the bootstrap machine
  scripts/ssh/sign-key.sh "$key_path" "$role" "$validity"

  # Run from the bootstrap machine against the target host
  scripts/ssh/install-ca-on-host.sh "$host_target"
EOF
}

ensure_ca() {
  local reuse_ca regenerate_ca ca_label ca_backup
  ca_label="ssh-ca"

  if [[ "$SKIP_CA" == "yes" ]]; then
    if [[ ! -f "$CA_KEY" ]]; then
      echo "[!] --skip-ca requested, but $CA_KEY does not exist."
      exit 1
    fi

    write_env_kv "${run_prefix}_CA_DIR" "$CA_DIR"
    write_env_kv "${run_prefix}_CA_KEY_PATH" "$CA_KEY"
    write_env_kv "${run_prefix}_CA_PUB_PATH" "$CA_PUB"
    write_env_kv "${run_prefix}_CA_LABEL" "$ca_label"
    write_env_kv "${run_prefix}_CA_PRESENT" "yes"
    write_env_kv "${run_prefix}_CA_REUSE" "yes"
    echo "[*] Reusing existing CA at $CA_KEY"
    return 0
  fi

  prompt ca_label "CA label" "$ca_label"
  write_env_kv "${run_prefix}_CA_DIR" "$CA_DIR"
  write_env_kv "${run_prefix}_CA_KEY_PATH" "$CA_KEY"
  write_env_kv "${run_prefix}_CA_PUB_PATH" "$CA_PUB"
  write_env_kv "${run_prefix}_CA_LABEL" "$ca_label"

  if [[ -f "$CA_KEY" ]]; then
    if [[ "$REUSE_CA" == "yes" ]]; then
      write_env_kv "${run_prefix}_CA_PRESENT" "yes"
      write_env_kv "${run_prefix}_CA_REUSE" "yes"
      echo "[*] Reusing existing CA at $CA_KEY"
      return 0
    fi

    yes_no reuse_ca "Existing CA found at $CA_KEY. Reuse it" "y"
    write_env_kv "${run_prefix}_CA_PRESENT" "yes"
    write_env_kv "${run_prefix}_CA_REUSE" "$reuse_ca"
    if [[ "$reuse_ca" == "yes" ]]; then
      return 0
    fi

    yes_no regenerate_ca "Back up the existing CA and generate a new one now" "n"
    if [[ "$regenerate_ca" != "yes" ]]; then
      echo "[!] Existing CA not reused; bootstrap aborted to avoid overwriting it."
      exit 1
    fi

    ca_backup="${CA_KEY}.${run_id}.bak"
    mv "$CA_KEY" "$ca_backup"
    if [[ -f "$CA_PUB" ]]; then
      mv "$CA_PUB" "${CA_PUB}.${run_id}.bak"
    fi
    write_env_kv "${run_prefix}_CA_BACKUP" "$ca_backup"
  fi

  if [[ "$REUSE_CA" == "yes" ]]; then
    echo "[!] --reuse-ca requested, but $CA_KEY does not exist."
    exit 1
  fi

  write_env_kv "${run_prefix}_CA_PRESENT" "no"
  write_env_kv "${run_prefix}_CA_REUSE" "no"
  mkdir -p "$CA_DIR"
  chmod 700 "$CA_DIR"
  ssh-keygen -t ed25519 -f "$CA_KEY" -C "$ca_label" >/dev/null
  chmod 600 "$CA_KEY"
  chmod 644 "$CA_PUB"
  echo "[+] CA ready at $CA_DIR"
  echo "[!] BACK THIS UP NOW (encrypted + offline)"
}

run_device() {
  local device_name role validity host_target install_local regenerate_keypair
  local key_path cert_path

  if [[ "$device_index" -eq 1 ]]; then
    prompt device_name "Device name" "$(default_device_name)"
  else
    prompt device_name "Device name"
  fi

  prompt role "Role / principal" "$(default_role_for_device "$device_name")"
  prompt validity "Validity" "$(default_validity_for_role "$role")"
  prompt host_target "Host target (user@host)" "$(default_host_for_device "$device_name" "$role")"
  yes_no regenerate_keypair "Regenerate the keypair for this device before signing" "n"
  yes_no install_local "Install on the target host now" "y"

  key_path="$HOME/.ssh/id_ed25519_${device_name}"
  cert_path="${key_path}-cert.pub"

  write_env_kv "${run_prefix}_DEVICE_${device_index}_NAME" "$device_name"
  write_env_kv "${run_prefix}_DEVICE_${device_index}_ROLE" "$role"
  write_env_kv "${run_prefix}_DEVICE_${device_index}_VALIDITY" "$validity"
  write_env_kv "${run_prefix}_DEVICE_${device_index}_HOST" "$host_target"
  write_env_kv "${run_prefix}_DEVICE_${device_index}_REGENERATE_KEYPAIR" "$regenerate_keypair"
  write_env_kv "${run_prefix}_DEVICE_${device_index}_INSTALL_LOCAL" "$install_local"
  write_env_kv "${run_prefix}_DEVICE_${device_index}_KEY_PATH" "$key_path"
  write_env_kv "${run_prefix}_DEVICE_${device_index}_CERT_PATH" "$cert_path"

  if [[ "$regenerate_keypair" == "yes" ]]; then
    if [[ -f "$key_path" || -f "${key_path}.pub" || -f "$cert_path" ]]; then
      echo "[*] Backing up existing files for $device_name before regeneration."
      backup_existing_keypair "$key_path"
    fi
    "$REPO_ROOT/scripts/ssh/create-device-key.sh" "$device_name"
  elif [[ -f "$key_path" || -f "${key_path}.pub" ]]; then
    echo "[!] Key already exists at $key_path; reusing existing keypair."
  else
    "$REPO_ROOT/scripts/ssh/create-device-key.sh" "$device_name"
  fi

  "$REPO_ROOT/scripts/ssh/sign-key.sh" "$key_path" "$role" "$validity"

  if [[ "$install_local" == "yes" ]]; then
    "$REPO_ROOT/scripts/ssh/install-ca-on-host.sh" "$host_target"
    echo "[+] Installed CA trust on $host_target"
  else
    echo "[*] Run these commands on the target machine:"
    print_command_block "$key_path" "$role" "$validity" "$host_target"
  fi

  write_env_kv "${run_prefix}_DEVICE_${device_index}_INSTALLED" "$install_local"
  device_index=$((device_index + 1))
}

main() {
  local add_another

  {
    printf '\n# run %s\n' "$run_id"
    write_env_kv "SSH_BOOTSTRAP_LAST_RUN_ID" "$run_id"
  } >> "$ENV_FILE"

  ensure_ca

  while true; do
    run_device
    yes_no add_another "Set up another device" "y"
    if [[ "$add_another" != "yes" ]]; then
      break
    fi
  done

  write_env_kv "${run_prefix}_DEVICE_COUNT" "$((device_index - 1))"
  echo "[+] Bootstrap journal written to $ENV_FILE"
}

main "$@"
