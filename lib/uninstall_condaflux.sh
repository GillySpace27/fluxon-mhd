#!/bin/bash
# Remove FLUX from the conda environment 'fluxenv'. Run by `make condauninstall`.
#
# Only FLUX's own files are removed, and only inside the environment. (This script used to delete the whole first
# folder of PDLLIB and of PERL5LIB whenever its path contained "flux", with no question asked. Any folder of yours
# under, say, ~/fluxons/ or .../envs/fluxenv/ matched.)

echo "Uninstalling condaFLUX..."
source "$(conda info --base)/etc/profile.d/conda.sh" || exit 1
conda activate fluxenv || exit 1

if [ -z "$CONDA_PREFIX" ] || [ "$(basename "$CONDA_PREFIX")" != "fluxenv" ]; then
    echo "Error: the conda environment 'fluxenv' is not active; nothing was removed." >&2
    exit 1
fi

rm -f "$CONDA_PREFIX/lib/libflux.a"
rm -rf "$CONDA_PREFIX/include/flux"

# Every perl library folder in the environment that holds Flux.pm: take out Flux and leave the rest alone.
find "$CONDA_PREFIX" -type f -name Flux.pm | while IFS= read -r pm; do
    d=$(dirname "$pm")
    echo "Removing the Flux modules from $d"
    rm -f "$d/Flux.pm"
    rm -rf "$d/Flux" "$d/auto/Flux" "$d/auto/share/dist/Flux"
done

echo "condaFlux uninstall complete."
