# Proves an installed FLUX works. Run by ../../install.sh as: flux-perl check_install.pl WORLD.flux [PREFIX]
# Loads what FLUX and fluxpype load, compiles one Inline::Pdlpp function (the footpoint placement needs a compiler
# at run time), finds an autoloaded FLUX function, then relaxes WORLD a little. Prints one line starting "FLUX works".
use strict;
use warnings;
use Cwd qw(getcwd);
use File::Temp qw(tempdir);
use POSIX ();
use Config;
use PDL;
use PDL::AutoLoader;
use Flux;
use Flux::World qw(read_world);

# The way fluxpype's hilbert.pm does it, but with the build folder out of the way.
BEGIN { require Inline; Inline->import(Config => DIRECTORY => tempdir(DIR => getcwd)); }
use Inline Pdlpp => <<'EOF';
pp_def('flux_check_add', Pars => 'a(); b(); [o]c();', Code => '$c() = $a() + $b();');
EOF

$| = 1;
my ($in, $prefix) = @ARGV;
our @KEEP;    # Flux objects can crash when freed, so none is freed before _exit

my $pm = $INC{'Flux.pm'};
die "loaded $pm, which is not under $prefix\n" if $prefix && $pm !~ m{^\Q$prefix\E/};

for my $m (qw(PDL::Transform PDL::GSL::INTEG PDL::GSL::INTERP PDL::Graphics::Gnuplot Inline::C Inline::Pdlpp
              Math::RungeKutta Math::Interpolate Math::Interpolator Parallel::ForkManager List::MoreUtils
              Config::IniFiles Text::CSV Chart::Gnuplot local::lib)) {
    eval "require $m; 1" or die "$m does not load: $@";
}

my $c = pdl(2)->flux_check_add(pdl(3));    # Inline::Pdlpp binds into PDL, so it is a method
die "the compiled Inline function gave $c, not 5\n" unless $c == 5;

my @found = grep { -e "$_/simple_relaxer.pdl" } map { s/^\+//r } @main::PDLLIB;
die "simple_relaxer.pdl is not on PDL's autoload path (PDLLIB): @main::PDLLIB\n" unless @found;

my $w = read_world($in);
push @KEEP, $w;
$w->forces(qw(f_pressure_equi2b f_curvature f_vertex4 b_eqa));
$w->{concurrency} = 0;    # serial
my $dt = $w->{dtau} || 0.1;
my @stiff;
for my $cycle (0 .. 4) {
    $w->update_neighbors(-1) if $cycle == 0;
    for (1 .. 50) { $w->update_force(0); $w->relax_step($dt); }
    my $h = $w->fw_stats;
    push @stiff, $h->{f_av} / $h->{fs_av} * 100;
    if ($cycle <= 1) { $w->fix_curvature(0.3, 0.1); $w->fix_proximity(2.5); }
}
# 2.01% on every machine where FLUX gives its recorded answers; the ARM and Mac bugs of 2026 ended at 10% and 69%.
die "relaxing $in ended at a stiffness of $stiff[-1]%, not about 2%: this build of FLUX gives wrong answers (@stiff)\n"
    unless abs($stiff[-1] - 2.01) < 0.5;

printf "\nFLUX works: PDL %s, Perl %vd, stiffness %.3g%% to %.3g%% in 250 steps, %s\n", $PDL::VERSION, $^V, $stiff[0], $stiff[-1], $pm;
POSIX::_exit(0);
