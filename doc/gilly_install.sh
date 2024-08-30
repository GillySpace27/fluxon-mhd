#!/bin/bash

# Set environment variables for installation directories
export PL_PREFIX="$HOME/Library/perl5"
export FL_PREFIX="$HOME/Library/flux"

# Ensure Homebrew is installed (Admin required)
if ! command -v brew &> /dev/null; then
    echo "Homebrew not found. Installing Homebrew..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    echo "Homebrew installed. Please run the commands displayed by the installer to add Homebrew to your PATH."
    exit 1
fi

# Install Perl via perlbrew
echo "Installing perlbrew and Perl 5.32.0..."
curl -L https://install.perlbrew.pl | bash
source "$HOME/Library/perl5/perlbrew/etc/bashrc"  # Load perlbrew into current shell
perlbrew init
perlbrew install perl-5.32.0 -as flux_perl
perlbrew switch flux_perl

# Install system dependencies (Admin required)
echo "Installing system dependencies (gnuplot, fftw, and cpanminus)..."
brew install gnuplot fftw
curl -L https://cpanmin.us | perl - --sudo App::cpanminus

# Set up local::lib for managing Perl modules
echo "Setting up local::lib..."
PERL_MM_OPT="INSTALL_BASE=$PL_PREFIX" cpanm local::lib
eval "$(perl -I$PL_PREFIX/lib/perl5 -Mlocal::lib=$PL_PREFIX)" >> ~/.zshrc

# Define the Perl version and local library path
PERL_VERSION=$(perl -e 'print $^V;')
LOCAL_LIB_DIR="$PL_PREFIX/lib/perl5/$PERL_VERSION"

# Create ~/.perldlrc if it doesn't exist and configure it
echo "Configuring ~/.perldlrc..."
if [ ! -f "$HOME/.perldlrc" ]; then
    touch "$HOME/.perldlrc"
fi

cat <<EOL >> "$HOME/.perldlrc"
push(\@INC, "$LOCAL_LIB_DIR");

require('PDL/default.perldlrc');

use PDL::AutoLoader;
\$PDL::AutoLoader::Rescan=1;

1;
EOL

echo "Configuration added to ~/.perldlrc"

# Install required Perl modules
echo "Installing required Perl modules..."
cpanm PDL
cpanm File::ShareDir
cpanm PDL::Graphics::Gnuplot
cpanm Math::RungeKutta
cpanm Term::ReadKey

# Install FLUX
echo "Installing FLUX..."
make everything

echo "Setup complete!"