#!/bin/zsh

# Ensure the script stops on first error
set -e

echo "\n\nInstalling FluxPipe using virtualenv and pip...\n"

# Check if virtualenv is installed, and if not, install it
if ! command -v virtualenv &>/dev/null; then
    echo "virtualenv not found. Installing virtualenv..."
    pip install virtualenv
else
    echo "virtualenv is already installed."
fi

# Create a new virtual environment
if [ ! -d "fluxenv_pip" ]; then
    echo "Creating a new virtual environment 'fluxenv_pip'..."
    virtualenv fluxenv_pip
else
    echo "Virtual environment 'fluxenv_pip' already exists."
fi

# Activate the virtual environment
echo "Activating virtual environment 'fluxenv_pip'..."
source fluxenv_pip/bin/activate

# Install packages from requirements-pip.txt
if [ -f "requirements-pip.txt" ]; then
    echo "Installing required Python packages from requirements-pip.txt..."
    pip install -r requirements-pip.txt
else
    echo "requirements-pip.txt not found. Skipping Python package installation."
fi

# Ensure any remaining dependencies are handled
if [ -f "requirements-conda.txt" ]; then
    echo "Installing any remaining dependencies from requirements-conda.txt (if applicable)..."
    pip install -r requirements-conda.txt || true
fi

# Install the package in editable mode (assuming setup.py or equivalent exists)
if [ -f "setup.py" ]; then
    echo "Installing the FluxPipe package in editable mode..."
    pip install -e .
else
    echo "setup.py not found. Skipping package installation."
fi

# Optional: make sure zshenv sources zshrc
if ! grep -qF "source ~/.zshrc" ~/.zshenv; then
    echo "Ensuring zshenv sources zshrc..."
    echo "source ~/.zshrc" >> ~/.zshenv
fi

# Install FLUXpipe PDL and other dependencies (if applicable)
cd fluxpipe/
# cpanm --installdeps .
# cpanm --notest --local-lib=local/ .

echo 'export PERL5LIB=$FL_PREFIX/fluxpipe/local/lib/perl5:$PERL5LIB' >> ~/.zshrc


echo "\n\nFluxPipe installation complete!\n\n"
echo "Remember to run 'source fluxenv_pip/bin/activate' before running 'python fluxpipe/fluxpipe/runners/config_runner.py'\n\n"
source fluxenv_pip/bin/activate


# Ask if the user wants to test the config_runner
echo -n "Do you want to test the config_runner? ([yes]/no): "
read response
if [[ "$response" == "yes" || "$response" == "y" || "$response" == "" ]]; then
    echo "Running the config_runner..."
    cd fluxpipe/
    python runners/config_runner.py
fi