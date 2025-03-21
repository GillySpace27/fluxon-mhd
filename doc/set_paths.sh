#!/bin/bash

# --- Part 1: Ensure ~/.perldlrc is properly set ---
required_content=$(cat <<'EOF'
require(q|PDL/default.perldlrc|);
use PDL::AutoLoader;
$PDL::AutoLoader::Rescan=1;
1;
EOF
)

# Path to the ~/.perldlrc file
perldlrc="$HOME/.perldlrc"

# Check if the required content is already in the ~/.perldlrc file
if [ -e "$perldlrc" ]; then
  if grep -Fxq "$required_content" "$perldlrc"; then
    echo "Content already exists in ~/.perldlrc"
  else
    echo "$required_content" >> "$perldlrc"
    echo "Appended required content to ~/.perldlrc"
  fi
else
  echo "$required_content" > "$perldlrc"
  echo "Created ~/.perldlrc and added required content"
fi

# --- Part 2: Compute new environment variable values ---

# Create activate.d and deactivate.d directories if they don't exist
mkdir -p "$CONDA_PREFIX/etc/conda/activate.d"
mkdir -p "$CONDA_PREFIX/etc/conda/deactivate.d"

# Compute a fresh PERL5LIB value by finding all directories containing Flux.pm
new_PERL5LIB=$(find "$CONDA_PREFIX" -name Flux.pm -exec dirname {} \; | tr '\n' ':')
new_PERL5LIB="${new_PERL5LIB%:}"  # Remove trailing colon, if any

# Compute a fresh PDLLIB value by finding the Flux module directory
new_PDLLIB=$(find "$CONDA_PREFIX" -type d -name "Flux" 2>/dev/null | grep "/share/dist/" | awk 'NR==1')

# --- Part 3: Generate the activation script ---
activation_script="$CONDA_PREFIX/etc/conda/activate.d/env_vars.sh"
cat > "$activation_script" <<EOL
#!/bin/bash
# Backup existing values so they can be restored on deactivation.
if [ -z "\$_OLD_PERL5LIB" ]; then
  export _OLD_PERL5LIB="\$PERL5LIB"
fi
if [ -z "\$_OLD_PDLLIB" ]; then
  export _OLD_PDLLIB="\$PDLLIB"
fi

# Set the new computed values.
export PERL5LIB="${new_PERL5LIB}"
export PDLLIB="${new_PDLLIB}"

# For verification:
echo "PERL5LIB is set to: \$PERL5LIB"
echo "PDLLIB is set to: \$PDLLIB"
EOL

chmod +x "$activation_script"
echo "Activation script created at $activation_script"

# --- Part 4: Generate the deactivation script ---
deactivation_script="$CONDA_PREFIX/etc/conda/deactivate.d/env_vars.sh"
cat > "$deactivation_script" <<EOL
#!/bin/bash
# Restore the original environment variable values.
if [ -n "\$_OLD_PERL5LIB" ]; then
  export PERL5LIB="\$_OLD_PERL5LIB"
  unset _OLD_PERL5LIB
else
  unset PERL5LIB
fi

if [ -n "\$_OLD_PDLLIB" ]; then
  export PDLLIB="\$_OLD_PDLLIB"
  unset _OLD_PDLLIB
else
  unset PDLLIB
fi
EOL

chmod +x "$deactivation_script"
echo "Deactivation script created at $deactivation_script"

echo "Setup complete. Upon activating the conda environment, the activation script will set PERL5LIB and PDLLIB, and deactivating will restore the original values."