# Macintosh Installation

Note that for some quasi-locked down Macintosh systems where the user does not have primary access to an admin user, a slightly different installation is required, outlined here.

## Perl requirements

```
(admin) brew install perl
```

```
(admin) brew install gnuplot
(admin) brew install fftw
```

```
(admin) curl -L https://cpanmin.us | perl - --sudo App::cpanminus
```

```
PERL_MM_OPT="INSTALL_BASE=~/Library/perl5" cpanm --local-lib=~/Library/perl5 local::lib
echo 'eval `perl -I ~/Library/perl5/lib/perl5 -Mlocal::lib=~/Library/perl5`' >> ~/.zprofile
```

Write the following to ~/.perldlrc, making sure to reference the location local perl libraries will be installed to.
```
push(@INC, "/Users/clowder/Library/perl5/lib/perl5/5.38.2");

require('PDL/default.perldlrc');

use PDL::AutoLoader;
$PDL::AutoLoader::Rescan=1;

1;

```

```
cpanm PDL
```

```
cpanm File::ShareDir
cpanm PDL::Graphics::Gnuplot
cpanm Math::RungeKutta
cpanm Term::ReadKey
```

## FLUX installation

```
export PL_PREFIX='/Users/clowder/Library/perl5'
export FL_PREFIX='/Users/clowder/Library/flux'
```

```
make everything
```
