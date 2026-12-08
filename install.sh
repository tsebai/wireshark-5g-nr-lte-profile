#!/usr/bin/env bash
set -euo pipefail

PROFILE_NAME="5G-NR-LTE-Field"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SOURCE_DIR="${SCRIPT_DIR}/profiles/${PROFILE_NAME}"

if [[ ! -d "${SOURCE_DIR}" ]]; then
  echo "Error: profile source directory not found: ${SOURCE_DIR}" >&2
  exit 1
fi

if [[ "$OSTYPE" == "darwin"* ]] && [[ -d "${HOME}/.config/wireshark" || ! -d "${HOME}/.wireshark" ]]; then
  BASE_DIR="${HOME}/.config/wireshark/profiles"
else
  BASE_DIR="${XDG_CONFIG_HOME:-${HOME}/.config}/wireshark/profiles"
fi

TARGET_DIR="${BASE_DIR}/${PROFILE_NAME}"
mkdir -p "${TARGET_DIR}"
cp -f "${SOURCE_DIR}/"* "${TARGET_DIR}/"

echo "[OK] Installed Wireshark profile '${PROFILE_NAME}' to: ${TARGET_DIR}"
echo "Select '${PROFILE_NAME}' in the bottom-right Wireshark status bar or run: wireshark -C ${PROFILE_NAME}"
