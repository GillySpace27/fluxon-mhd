export PL_PREFIX='$HOME/Library/perl5'
export FL_PREFIX='$HOME/Library/flux'


## Perl requirements

(Admin) **Install Homebrew if not present**
> /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

Then run the two commands it outputs at the end

<!-- (Admin) **brew install perl** -->

Run this command
>PERL_MM_OPT="INSTALL_BASE=$HOME/Library/perl5" cpanm local::lib
eval "$(perl -I$HOME/Library/perl5/lib/perl5 -Mlocal::lib=$HOME/Library/perl5)">> ~/.zshrc

# Get perl with perlbrew
curl -L https://install.perlbrew.pl | bash
perlbrew init
perlbrew install perl-5.32.0 -as flux_perl
perlbrew switch flux_perl


(Admin) brew install gnuplot

(Admin) brew install fftw

(Admin) curl -L https://cpanmin.us | perl - --sudo App::cpanminus

# Define the Perl version and local library path
PERL_VERSION=$(perl -e 'print $^V;')
LOCAL_LIB_DIR="$HOME/Library/perl5/lib/perl5/$PERL_VERSION"

# Create ~/.perldlrc if it doesn't exist
if [ ! -f "$HOME/.perldlrc" ]; then
    touch "$HOME/.perldlrc"
fi

# Append the required lines to ~/.perldlrc
cat <<EOL >> "$HOME/.perldlrc"
push(\@INC, "$LOCAL_LIB_DIR");

require('PDL/default.perldlrc');

use PDL::AutoLoader;
\$PDL::AutoLoader::Rescan=1;

1;
EOL

# Echo confirmation
echo "Configuration added to ~/.perldlrc"

cpanm PDL

cpanm File::ShareDir
cpanm PDL::Graphics::Gnuplot
cpanm Math::RungeKutta
cpanm Term::ReadKey

## FLUX installation
make everything