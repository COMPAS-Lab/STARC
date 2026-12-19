# Puts the RISC-V GNU toolchain (riscv64-unknown-elf-*) on PATH.
# Set RISCV to your toolchain install prefix before sourcing (default: /opt/riscv).
export RISCV="${RISCV:-/opt/riscv}"
export PATH="$PATH:$RISCV/bin"
