#!/bin/bash
# Puts the Xilinx Vivado tools on PATH.
#
# Usage:  source optbashrc.sh [short_version]
#   short_version  Vivado version without the leading "20" (default: 20.1 -> Vivado 2020.1)
#
# Environment:
#   XILINX_INSTALL_DIR   Root of your Xilinx installation (default: /tools/Xilinx).
#   XILINXD_LICENSE_FILE Set this yourself if your IP licenses come from a license server
#                        (e.g. port@your-license-server) or a local .lic file.

VIVADO_VERSION="20${1:-20.1}"
XILINX_INSTALL_DIR="${XILINX_INSTALL_DIR:-/tools/Xilinx}"

if [ "$(getconf LONG_BIT)" = "64" ]; then
    source "$XILINX_INSTALL_DIR/Vivado/$VIVADO_VERSION/settings64.sh"
else
    echo "Vivado $VIVADO_VERSION requires 64-bit Linux." >&2
fi
