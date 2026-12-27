#!/usr/bin/env bash
# Install the FLUX core (the C library, its Perl modules, and everything they need) with one command:
#
#   ./install.sh                     # into ~/.local/flux
#   ./install.sh --prefix DIR        # somewhere else
#   ./install.sh --no-packages       # never call apt or Homebrew; stop and list what is missing
#   ./install.sh --perl PATH         # build for this Perl (default: Ubuntu/Debian /usr/bin/perl, Mac Homebrew's,
#                                    #   otherwise the first `perl` on PATH, e.g. a conda environment's)
#
# It gets ready-made packages from apt (Ubuntu, Debian) or Homebrew (Mac), takes the few Perl modules those do not
# have from CPAN, builds FLUX in a temporary copy, installs it under the prefix, and then relaxes a small world to
# prove that it works. Nothing outside the prefix is written except those packages: no shell startup file is edited.
#
# Use the result through PREFIX/bin/flux-perl, which is Perl with FLUX on its path.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)

prefix=${FLUX_HOME:-$HOME/.local/flux}
packages=1
perl=
while [ $# -gt 0 ]; do
  case $1 in
    --prefix) prefix=${2:?--prefix needs a folder}; shift 2 ;;
    --perl) perl=${2:?--perl needs a path}; shift 2 ;;
    --no-packages) packages=0; shift ;;
    -h|--help) sed -n '2,/^set -/{/^set -/d;s/^# \{0,1\}//;p;}' "$0"; exit 0 ;;
    *) echo "Unknown option: $1 (try --help)" >&2; exit 2 ;;
  esac
done

say() { printf '\n==> %s\n' "$*"; }
die() { printf '\nFLUX was not installed: %s\n' "$*" >&2; exit 1; }

# Settings meant for other Perls leak into builds (another user's PERL5LIB is the usual one), so start clean.
unset PERL5LIB PERL5OPT PDLLIB PERL_MM_OPT PERL_MB_OPT PERL_LOCAL_LIB_ROOT FL_PREFIX PL_PREFIX MAKEFLAGS

case $prefix in
  *[[:space:]]*) die "the prefix '$prefix' has a space in it, which Perl's build tools cannot handle. Use --prefix." ;;
  /*) ;;
  *) prefix=$PWD/$prefix ;;
esac
mkdir -p "$prefix/bin" || die "cannot write to $prefix"
log=$prefix/install.log
: > "$log"

# What FLUX and fluxpype load, and the Ubuntu/Debian package that has it ("-" = CPAN only).
modules="
PDL                      pdl
PDL::Transform           pdl
PDL::GSL::INTEG          pdl
PDL::GSL::INTERP         pdl
PDL::Graphics::Gnuplot   libpdl-graphics-gnuplot-perl
File::ShareDir           libfile-sharedir-perl
File::ShareDir::Install  libfile-sharedir-install-perl
Inline::C                libinline-c-perl
Parallel::ForkManager    libparallel-forkmanager-perl
List::MoreUtils          liblist-moreutils-perl
Config::IniFiles         libconfig-inifiles-perl
Text::CSV                libtext-csv-perl
Chart::Gnuplot           libchart-gnuplot-perl
local::lib               liblocal-lib-perl
Math::RungeKutta         -
Math::Interpolate        -
Math::Interpolator       -
"

have() { PERL5LIB="$prefix/lib/perl5" "$perl" -e 'eval "require $ARGV[0]; 1" or exit 1' "$1" >/dev/null 2>&1; }
missing() { # the modules that do not load, or (with "apt") their packages
  echo "$modules" | while read -r m p; do
    [ -n "$m" ] || continue
    if [ "${1:-}" = apt ]; then [ "$p" != - ] || continue; fi
    have "$m" || { if [ "${1:-}" = apt ]; then echo "$p"; else echo "$m"; fi; }
  done | sort -u | tr '\n' ' '
}
run() { # run quietly into the log; on failure show the end of it
  "$@" >> "$log" 2>&1 || { tail -n 30 "$log" >&2; die "this step failed: $*  (full log: $log)"; }
}
as_root() { if [ "$(id -u)" = 0 ]; then "$@"; else sudo "$@"; fi; }

# ---------------------------------------------------------------- packages
os=$(uname -s)
if [ "$os" = Darwin ]; then
  xcode-select -p >/dev/null 2>&1 || die "Apple's compiler is missing. Run: xcode-select --install"
  if [ -z "$perl" ]; then
    command -v brew >/dev/null || die "Homebrew is missing. Get it from https://brew.sh, then run this again."
    # Homebrew's Perl, not Apple's: Apple's is old and comes without what is needed to compile modules.
    want=
    for f in perl cpanminus gnuplot gsl; do brew list --formula "$f" >/dev/null 2>&1 || want="$want $f"; done
    # Homebrew has no ready-made gnuplot for Intel Macs any more; compiling it brings in all of Qt.
    case "$(uname -m)$want " in
      x86_64*" gnuplot "*) die "on an Intel Mac, Homebrew would compile gnuplot and Qt from source, which takes hours.
Use conda instead (doc/install.md, 'conda'), or run 'brew install gnuplot' yourself and then this again." ;;
    esac
    if [ -n "$want" ]; then
      [ "$packages" = 1 ] || die "missing Homebrew packages. Run: brew install$want"
      say "Installing with Homebrew:$want"
      # shellcheck disable=SC2086
      run brew install $want
    fi
    perl=$(brew --prefix perl)/bin/perl
  fi
elif command -v apt-get >/dev/null && { [ -z "$perl" ] || [ "$perl" = /usr/bin/perl ]; }; then
  # Ubuntu's own Perl, even when another is first on PATH: its ready-made PDL loads in no other Perl.
  perl=/usr/bin/perl
  want=
  command -v cc >/dev/null && command -v make >/dev/null || want="build-essential"
  command -v gnuplot >/dev/null || want="$want gnuplot-nox"
  command -v cpanm >/dev/null || [ -z "$(missing)" ] || want="$want cpanminus"
  [ -x $perl ] && mods=$(missing apt) || mods="perl $(echo "$modules" | awk 'NF==2 && $2!="-" {print $2}' | sort -u | tr '\n' ' ')"
  want=$(echo $want $mods)
  if [ -n "$want" ]; then
    [ "$packages" = 1 ] || die "missing packages. Run: sudo apt-get install $want"
    say "Installing with apt: $want"
    run as_root apt-get update
    # shellcheck disable=SC2086
    run as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends $want
  fi
  # From PDL 2.100 (Debian 13), PDL::GSL is a separate package; where there is none, CPAN's needs the GSL headers.
  if [ "$packages" = 1 ] && ! have PDL::GSL::INTEG; then
    gsl=libpdl-gsl-perl
    apt-cache show $gsl >/dev/null 2>&1 || gsl=libgsl-dev
    say "Installing with apt: $gsl"
    run as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends $gsl
  fi
fi
perl=$(command -v "${perl:-perl}") || die "no perl found"
for t in cc make gnuplot; do
  command -v $t >/dev/null || die "'$t' is missing. Install a C compiler, make and gnuplot, then run this again (doc/install.md lists the packages)."
done
say "Using $perl ($("$perl" -e 'printf "%vd", $^V'))"

want=$(missing)
# Ubuntu 22.04's Alien::Gnuplot fails when the script comes from a pipe, which is how fluxpype runs scene relaxations.
piped() { # does a several-line script on standard input load module $2 in Perl $1?
  printf 'use strict; use warnings;\nuse PDL; use %s;\nuse JSON::PP; use Digest::SHA;\nmy $x = 1;\nprint "ok\\n";\n' "$2" \
    | PERL5LIB="$prefix/lib/perl5" "$1" - 2>> "$log" | grep '^ok' >/dev/null
}
piped "$perl" Alien::Gnuplot \
  || case " $want" in *" PDL::Graphics::Gnuplot "*) ;; *) want="Alien::Gnuplot $want" ;; esac
if [ -n "$want" ]; then
  cpanm=$(command -v cpanm) || die "these Perl modules are missing: $want
Install cpanminus (the 'cpanm' command) and run this again (doc/install.md lists the packages)."
  say "Building from CPAN, into $prefix: $want"
  case " $want" in *" PDL "*) echo "    PDL itself is in the list; compiling it takes several minutes." ;; esac
  jobs=$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 2)
  # Run cpanm with our Perl, whatever its first line says: cpanm of another Perl installs where ours never looks.
  cpan() { run "$perl" "$cpanm" --verbose --notest --local-lib "$prefix" "$@"; }
  # Perls before 5.38 come with a MakeMaker that rejects Math::Interpolate ("MIN_PERL_VERSION ... not in a recognized
  # format").
  "$perl" -e 'use ExtUtils::MakeMaker 7.70' 2>/dev/null || cpan ExtUtils::MakeMaker
  # PDL first and alone, so that the PDL:: modules find it.
  case " $want" in *" PDL "*) MAKEFLAGS=-j$jobs cpan PDL ;; esac
  # shellcheck disable=SC2086
  want=$(for m in $want; do have "$m" && [ "$m" != Alien::Gnuplot ] || echo "$m"; done)
  # By its file name: CPAN's own index does not list this one, and MetaCPAN, which does, is not always up.
  want=$(echo "$want" | sed 's|Math::Interpolator|ZEFRAM/Math-Interpolator-0.005.tar.gz|')
  # shellcheck disable=SC2086
  [ -z "$want" ] || cpan $want
  want=$(missing)
  [ -z "$want" ] || die "these Perl modules still do not load: $want (log: $log)"
fi

# ---------------------------------------------------------------- build
say "Building FLUX into $prefix"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
# A temporary copy: leftovers of an earlier build (another Perl's, another prefix's) never get in.
cp -R "$here/Makefile" "$here/include" "$here/lib" "$here/pdl" "$tmp/"
find "$tmp" \( -name '*.o' -o -name '*.a' -o -name '*.f.c' -o -name blib -o -name pm_to_blib \
  -o -path "$tmp/pdl*/Makefile" -o -name 'Makefile.old' -o -name 'MYMETA.*' \) -prune -exec rm -rf {} +
(
  export PATH="$(dirname "$perl"):$PATH" PERL5LIB="$prefix/lib/perl5" GNUTERM=dumb
  # -ffp-contract=off: without it ARM compilers fuse a*b+c, and results differ from other machines in the last digits.
  run make -C "$tmp" everything FL_PREFIX="$prefix" PL_PREFIX="$prefix" OPT="${OPT--O2 -ffp-contract=off}"
)

# ---------------------------------------------------------------- flux-perl
share=$(PERL5LIB="$prefix/lib/perl5" "$perl" -MFile::ShareDir=dist_dir -e 'print dist_dir(q(Flux))')
stock=$("$perl" -e 'print join ":", grep { !/^\./ } @INC')
# conda's Perl finds its compiler's system headers through CONDA_PREFIX, which is unset until `conda activate`.
conda=$(cd "$(dirname "$perl")/.." && pwd)
if [ -d "$conda/conda-meta" ]; then conda="export CONDA_PREFIX=\"$conda\""; else conda=; fi
cat > "$prefix/bin/flux-perl" <<EOF
#!/bin/sh
# Perl with FLUX on its path. Written by fluxon-mhd/install.sh; run that again to change it.
# FLUX's modules and this Perl's own come before anything already in PERL5LIB, so an old entry cannot shadow them.
case ":\${PERL5LIB:-}:" in
  *":$prefix/lib/perl5:"*) ;;
  *) PERL5LIB="$prefix/lib/perl5:$stock\${PERL5LIB:+:\$PERL5LIB}" ;;
esac
case ":\${PDLLIB:-}:" in  # where PDL looks for FLUX's simple_relaxer and the other autoloaded functions
  *":+$share:"*) ;;
  *) PDLLIB="+$share\${PDLLIB:+:\$PDLLIB}" ;;
esac
# Last on PATH, for shells and services that lack them: gnuplot, and the compiler that Inline calls.
PATH="\$PATH:$(dirname "$(command -v gnuplot)"):$(dirname "$perl")"
export PERL5LIB PDLLIB PATH
$conda
exec "$perl" "\$@"
EOF
chmod +x "$prefix/bin/flux-perl"

# ---------------------------------------------------------------- check
say "Checking: loading everything, compiling one Inline function, relaxing a small world"
( cd "$tmp" && run "$prefix/bin/flux-perl" "$here/pdl/t/check_install.pl" "$here/pdl/menagerie/simple-4.flux" "$prefix" )
piped "$prefix/bin/flux-perl" Flux \
  || die "FLUX does not load when a script is piped to Perl, as fluxpype does (log: $log)"
grep "^FLUX works" "$log" | tail -n 1

cat <<EOF

FLUX is installed in $prefix.
Run FLUX scripts with:  $prefix/bin/flux-perl your_script.pl
To remove it:           rm -r $prefix
EOF
