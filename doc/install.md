# Installing FLUX

One command, on Ubuntu, Debian or an Apple silicon Mac (for an Intel Mac, see [conda](#other-linux-systems-and-conda)):

```sh
git clone https://github.com/GillySpace27/fluxon-mhd.git
cd fluxon-mhd
./install.sh
```

It ends with a line that starts `FLUX works:`. That line is printed only after a small world has been relaxed with the FLUX it just built.

**Using [fluxpype](https://github.com/GillySpace27/fluxpype)?** Skip this page. fluxpype's own `./install.sh` runs this one for you.

## What it does

1. **Packages.** On Ubuntu and Debian it uses `apt`, which has PDL and nearly every Perl module ready made. On a Mac it uses [Homebrew](https://brew.sh) for Perl, gnuplot and GSL. It asks for your password if `apt` needs it.
2. **The remaining Perl modules**, from CPAN. On Ubuntu and Debian these are three small ones: `Math::RungeKutta`, `Math::Interpolate` and `Math::Interpolator`. On a Mac, PDL is compiled too, which takes several minutes.
3. **FLUX itself**, compiled with `-O2` in a temporary copy, so leftovers of an earlier build cannot get in.
4. **A check**: every module loads, a compiled `Inline::Pdlpp` function runs, the autoloaded functions are found, and a small world relaxes to its known answer.

Everything goes into `~/.local/flux` (change it with `--prefix DIR`), and `rm -r ~/.local/flux` removes it. No shell startup file is edited. `./install.sh --help` lists the options.

## Running FLUX scripts

Use `flux-perl`, which is Perl with FLUX on its path:

```sh
~/.local/flux/bin/flux-perl your_script.pl
```

It sets `PERL5LIB` and `PDLLIB` for that one command. If you would rather type `perl`, put these in your shell startup file instead, with the paths printed by the last command:

```sh
~/.local/flux/bin/flux-perl -e 'print "export PERL5LIB=$ENV{PERL5LIB}\nexport PDLLIB=$ENV{PDLLIB}\n"'
```

## Other Linux systems, and conda

Anywhere else, install a C compiler, `make`, gnuplot, GSL, Perl with its headers, and `cpanm` yourself. `./install.sh` then compiles PDL and the other modules from CPAN for the first `perl` on your `PATH`.

On AlmaLinux, Rocky or RHEL 9:

```sh
sudo dnf install -y epel-release
sudo dnf install -y --enablerepo=crb git gcc gcc-c++ make gnuplot gsl-devel perl perl-devel perl-App-cpanminus
```

In conda, inside the environment you want FLUX in. This is also the way on an Intel Mac, where Homebrew has no ready-made gnuplot any more and would compile it, and Qt with it, for hours:

```sh
conda install -c conda-forge c-compiler make gnuplot gsl perl perl-app-cpanminus
./install.sh --perl "$CONDA_PREFIX/bin/perl"
```

## Changing the C code

Run `./install.sh` again after an edit; it rebuilds everything in seconds once the packages are there. The plain Makefile still works too:

```sh
make everything FL_PREFIX=DIR PL_PREFIX=DIR OPT=-O2
```

`FL_PREFIX` is where `libflux.a` and the headers go, `PL_PREFIX` where the Perl modules go, and `OPT` adds compiler flags. Without `OPT` the C library is built with no optimization.

## When something goes wrong

The full output is in `~/.local/flux/install.log`; the last lines are shown when a step fails.

| Message | Cause | Fix |
|---|---|---|
| `Can't locate Flux.pm in @INC` | A plain `perl` was used. | Use `flux-perl`. |
| `Undefined subroutine ... cannot be autoloaded` | `PDLLIB` does not name FLUX's folder of PDL functions. | Use `flux-perl`. |
| `Perl API version ... does not match` or `loadable object and perl binaries are mismatched` | A module built for another Perl was found, usually through an old `PERL5LIB` line in `~/.zprofile`, `~/.zshrc` or `~/.bashrc`. | Remove that line, open a new terminal. |
| `Base class package "Inline::C" is empty` | `Inline::C` is missing from this Perl. | Run `./install.sh` again. |
| gnuplot is not found by PDL | gnuplot is not on `PATH`. | `export GNUPLOT_BINARY=$(command -v gnuplot)` |
| A Perl file "cannot be found" although it is there | It has a syntax error. | Check it with `flux-perl -c FILE`. |

## What used to go wrong

The earlier guides (in the git history as `install-linux.md`, `install-macos.md` and `install-macos-brew.md`) had these traps, all fixed here:

- **31 CPAN modules built by hand**, including PDL, on systems that have it ready made. FLUX and fluxpype load 17.
- **`make condaflux` could delete your files.** Its uninstall step removed the whole first folder of `PDLLIB` and of `PERL5LIB` whenever the path contained "flux". It now removes only FLUX's own files, and only inside the conda environment.
- **`make condaflux` stopped on Ubuntu and Debian** with `source: not found`.
- **A good build ended in an error**, `Can't locate Flux.pm`, unless `PERL5LIB` already pointed at the folder about to be created.
- **A second build went to the first one's folder**, or kept using another Perl, because `pdl/Makefile` was made once and then reused.
- **An old `/usr/local/lib/libflux.a` was linked silently** in place of the new one.
- **The C code did not compile with GCC 15**, the newest release and the one conda gives you: its default language is C23, which rejects FLUX's older function declarations. The build now asks for C11.
- **Autoloaded functions were not found** until `PDLLIB` was set by hand.
- **Wrong answers on ARM chips and Macs.** `char` is unsigned on ARM Linux, and four places in the C code read a variable before it was set. On those machines FLUX built without a complaint and then relaxed to a wrong state. The installer now refuses a build that does not reach the known answer.
