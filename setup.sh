#!/usr/bin/env bash
# Checks your tools. Run with: ./setup.sh
if [ "$(id -u)" -eq 0 ] && [ -n "${SUDO_USER:-}" ]; then echo "Run this without sudo: ./setup.sh (with sudo, the files it creates belong to root)." >&2; exit 1; fi
if ! command -v shellcheck >/dev/null; then echo "Install shellcheck first:  sudo apt install shellcheck"; exit 1; fi
echo "shellcheck $(shellcheck --version | sed -n 's/^version: //p') is installed."
echo "The legacy scripts are in scripts/. Start with:  shellcheck scripts/*.sh"
