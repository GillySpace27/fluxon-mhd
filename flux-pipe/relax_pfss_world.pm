use pdl_pipe_helper;

use Time::HiRes qw(clock_gettime sleep);
use File::Path;
use File::Basename;

sub relax_pfss_world{
    my ($world_out_dir, $full_world_path, $do_relax, $do_steps, $relax_threshold, $max_cycles, $timefile, $n_fluxons_wanted, $N_actual, $datdir, $batch_name, $CR) = @_;

    print "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~\n";
    print "(pdl) Relax the Initial World State from PFSS\n";
    print "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~\n";
    print "\n";

    my ($found_file_path, $stepnum) = find_highest_numbered_file($world_out_dir);
    my ($second_file_present, $file_path_relaxed) = check_second_file_presence($full_world_path);

    if ($second_file_present) {
        print "\tFound a relaxed file: $file_path_relaxed";
        } 
    else {
        print "\tNo relaxed file found, so we will relax the world.\n\n";
    }

    my $directory = dirname($full_world_path);
    my $file_name_relaxed = $directory."/".$file_path_relaxed;
    $stepnum = $stepnum || 0;

    my $do_the_relax = ($do_relax || not $second_file_present);


    if ($do_the_relax){
        relax_now(@_);
    } else {
        skip_relax(@_);
    }
}


sub relax_now_old {
    my ($world_out_dir, $full_world_path, $do_relax, $do_steps, $relax_threshold, $max_cycles, $timefile, $n_fluxons_wanted, $N_actual, $datdir, $batch_name, $CR) = @_;

    # print "Press Enter to Confirm...";
    print "\tLoading World...\n\n";
    our $this_world_orig = read_world($full_world_path);
    use Storable qw(dclone);
    our $this_world_relaxed = dclone($this_world_orig);

    $this_world_relaxed->{concurrency} = 12;
    $this_world_relaxed->forces('f_pressure_equi2b', 'f_curvature', 'f_vertex4', 'b_eqa'); # OLD
    # $this_world_relaxed->forces('b_eqa', 'f_p_eqa_perp', 'f_curv_hm', 'f_vert4'); # NEW
    # Forces:
        # Update magnetic field, 
        # perpendicular magnetic pressure force,
        # magnetic curvature force (try also _m rather than _hm),
        # sudo force keeping vertices seperated

    my $cycle = 0;
    my $stiff = 100;
    my $round_stiff = 100;
    my $did_steps = 0;
    my $broken = 0;
    my $flen = 0; 
    my $delta = 10000;
    my $first = 1;
    my $N_proxfix = 0;
    my $N_curvefix = 0;
    my $PI = 3.1415926535897932384626433832795;

    my $use_fix_factors = 0;
    my $prox_factor = 1.0; # scale factor
    my $curve_factor = 20 * ($PI/180); # degrees to radians
    my $curve_factor_low = 5.0 * ($PI/180); # degrees to radians

    my $starttime = clock_gettime();
    my $N_vertices = $this_world_relaxed->fw_stats->{n};

    # # # Begin the Computation!! # # #

    while ($stiff > $relax_threshold and $cycle < $max_cycles and $broken < 3) {
        $cycle = $cycle  + 1;

        if (!$first){
            # print "\n\tFixing Geometry (prox_factor = $prox_factor, curve_factor = [$curve_factor, $curve_factor_low])...\n";

            print "\n\tFixing Geometry (prox_factor = " . sprintf("%.4g", $prox_factor) . 
                ", curve_factor = [" . sprintf("%.4g", $curve_factor) . 
                ", " . sprintf("%.4g", $curve_factor_low) . "])...\n";

            if ($use_fix_factors) {
                $this_world_relaxed->update_neighbors(0);
                $N_curvefix = $this_world_relaxed->fix_curvature($curve_factor, $curve_factor_low); # inputs are in radians, High and Low angle thresholds. Model.c line 2419
                $N_proxfix = $this_world_relaxed->fix_proximity($prox_factor); # Model.c line 2311
                $this_world_relaxed->update_neighbors(0);
            }

            my @fluxons = $this_world_relaxed->fluxons;
            my $N_flux = scalar @fluxons;
            $N_vertices = $this_world_relaxed->fw_stats->{n};
            $delta = $N_proxfix + $N_curvefix;
            print "\t\tFluxons: $N_flux, Verts: $N_vertices, Proximity Fix: $N_proxfix, Curvature Fix: $N_curvefix, (delta: $delta)\n";
        }
        $first = 0;

        if (abs($delta) < (0.05*$N_vertices)) {
            $do_steps = int($do_steps * 2.0);
            $first=1;
            $delta = 10000;
        }

        print "\n\tRelaxing PFSS model for $do_steps steps to " . sprintf("%.4g", $relax_threshold) ."\% stiffness...\n\n";
        simple_relaxer($this_world_relaxed,0,$do_steps,{disp_n=>0, print_n=>50, render_opt=>{'dev'=>'qt'}});
        $did_steps += $do_steps;
        print("\n\n\n");


        $relax_threshold = $relax_threshold * 1.1;

       
        my $h = $this_world_relaxed->fw_stats;
        $stiff = $h->{f_av}/$h->{fs_av}*100;

        $round_stiff = sprintf("%.2f", $stiff);
        $stepnum = $did_steps;
        my $round_time = sprintf("%.2f", (clock_gettime()-$starttime));

        print("\tCumulative relaxation time: $round_time seconds, $stepnum steps\n");

        if ($stiff > 99){
            $broken = $broken + 1;
        } else {
            $broken = 0;
        }
        # print "\n \nSTIFFNESS IS $stiff, cycle = $cycle\n";
    
        if ($broken >= 2){
            open my $fhh, ">>", $timefile or die "Cannot open file: $!";
            # printf $fhh, "Success: 0, fluxons: %d, steps: %d, stiff: %f, n_out: %d", $N_actual, $stepnum, $stiff, $flen;
            print $fhh "n_want: $n_fluxons_wanted, n_actual: $N_actual, n_out: $flen, Success: 0, steps: $stepnum, stiff: $round_stiff";
            close $fhh;
            die "\n \n TOO MANY FLUXONS! Reduce N_flux.\n \n \n";

        }
    }
    print "\tRelaxation Complete in $stepnum Steps \n";
    # print("Cumulative relaxation time: ".(clock_gettime()-$starttime)." seconds\n");

    open my $fhh, ">>", $timefile or die "Cannot open file: $!";
    # printf $fhh, "Success: 1, fluxons: %d, steps: %d, stiff %.2f, n_out: %d", $N_actual, $stepnum, $stiff, $flen;
    print $fhh "n_want: $n_fluxons_wanted, n_actual: $N_actual, n_out: $flen, Success: 1, steps: $stepnum, stiff: $round_stiff, ";
    close $fhh;



    # Save the World
    # $world_out_dir = $datdir."/batches/$batch_name/cr".$CR.'/rlx/';


    ## print $out_world;
    my $out_world=$full_world_path;
    substr($out_world, -5)="_relaxed_s$stepnum.flux";
    my $short_world_path = shorten_path($out_world);
    print "\n\n**Saving the World to $short_world_path\n";
    my $world_out_dir = dirname($out_world);
    if (! -d $world_out_dir ) {mkpath($world_out_dir) or die "Failed to create directory: $world_out_dir $!\n";}
    $this_world_relaxed->write_world($out_world);
    # my $short_world_out_path = shorten_path($world_out_dir);

    # # print "\n\tWorld saved to $short_world_out_path";
    return $this_world_orig, $this_world_relaxed, $stepnum
}

sub load_worlds {
    my $full_world_path = shift;
    print "\tLoading World...\n\n";
    our $this_world_orig = read_world($full_world_path);
    use Storable qw(dclone);
    our $this_world_relaxed = dclone($this_world_orig);
    return ($this_world_orig, $this_world_relaxed);
}

sub save_world {
    my ($this_world_relaxed, $full_world_path) = @_;

    # print "\tSaving World...\n\n";
    my $short_world_path = shorten_path($full_world_path);
    print "\n\n**Saving the World to $short_world_path...";
    my $world_out_dir = dirname($full_world_path);
    if (! -d $world_out_dir ) {mkpath($world_out_dir) or die "Failed to create directory: $world_out_dir $!\n";}
    $this_world_relaxed->write_world($full_world_path);
    print("Done!\n\n");


}

sub relax_now {
    my ($world_out_dir, $full_world_path, $do_relax, $do_steps, $relax_threshold, $max_cycles, $timefile, $n_fluxons_wanted, $N_actual, $datdir, $batch_name, $CR) = @_;

    # Load the worlds
    ($this_world_orig, $this_world_orig) = load_worlds($full_world_path);

    # Relax the world
    $this_world_relaxed = relax_basic($this_world_orig, $do_steps, $relax_threshold, $max_cycles);
    

    # open my $fhh, ">>", $timefile or die "Cannot open file: $!";
    # print $fhh "n_want: $n_fluxons_wanted, n_actual: $N_actual, n_out: $flen, Success: 1, steps: $stepnum, stiff: $round_stiff, ";
    # close $fhh;

    # Save the World
    $out_path = $full_world_path;
    substr($out_path, -5)="_relaxed_s$stepnum.flux";
    save_world($this_world_relaxed, $out_path);

    # my $short_world_out_path = shorten_path($world_out_dir);

    # # print "\n\tWorld saved to $short_world_out_path";
    return $this_world_orig, $this_world_relaxed, $stepnum
}

sub skip_relax{
        my ($world_out_dir, $full_world_path, $do_relax, $do_steps, $relax_threshold, $max_cycles, 
    $timefile, $n_fluxons_wanted, $N_actual, $datdir, $batch_name, $CR) = @_;

    print "\n\tSkipped relaxation! Already have relaxed file. Loading...\n \n";
    # # print $found_file_path;

    print"\t\tLoading relaxed world...\n";
    my $this_world_relaxed = read_world($file_name_relaxed);

    if ($file_name_relaxed =~ /_s(\d+)\.flux$/) {
        $stepnum = $1;
        # print "A STEPS ARE $stepnum";

    } else {
        print "Couldn't load relaxed world file!";
        die;
    }

    # print "\n";
    print"\n\t\tLoading pfss world...\n";
    my $this_world_orig = read_world($full_world_path);

    print "\n\n\tWorlds Successfully loaded!";
    print "\n \n";
    print "\t\t\t```````````````````````````````\n \n\n";
    # print($found_file_path)
    # $this_world_orig = read_world($found_file_path);
    return $this_world_orig, $this_world_relaxed, $stepnum
}

sub relax_basic {
    # my ($world_out_dir, $full_world_path, $do_relax, $do_steps, $relax_threshold, $max_cycles, $timefile, $n_fluxons_wanted, $N_actual, $datdir, $batch_name, $CR) = @_;     
    my ($this_world_relaxed, $do_steps, $relax_threshold, $max_cycles, $new_forces) = @_;   

    $this_world_relaxed->{concurrency} = 12;
    if ($new_forces){
        $this_world_relaxed->forces('b_eqa', 'f_p_eqa_perp', 'f_curv_hm', 'f_vert4'); # NEW
    }else {
        $this_world_relaxed->forces('f_pressure_equi2b', 'f_curvature', 'f_vertex4', 'b_eqa'); # OLD
    }
    # Forces:
        # Update magnetic field, 
        # perpendicular magnetic pressure force,
        # magnetic curvature force (try also _m rather than _hm),
        # sudo force keeping vertices seperated

    my $cycle = 0;
    my $stiff = 100;
    my $round_stiff = 100;
    my $did_steps = 0;
    my $broken = 0;
    my $flen = 0; 
    my $delta = 10000;
    my $first = 1;
    my $N_proxfix = 0;
    my $N_curvefix = 0;
    my $PI = 3.1415926535897932384626433832795;

    my $use_fix_factors = 1;
    my $prox_factor = 1.0; # scale factor
    my $curve_factor = 20 * ($PI/180); # degrees to radians
    my $curve_factor_low = 5.0 * ($PI/180); # degrees to radians

    my $starttime = clock_gettime();
    my $N_vertices = $this_world_relaxed->fw_stats->{n};

    # # # Begin the Computation!! # # #

    while ($stiff > $relax_threshold and $cycle < $max_cycles and $broken < 3) {
        $cycle = $cycle  + 1;

        if (!$first){
            # print "\n\tFixing Geometry (prox_factor = $prox_factor, curve_factor = [$curve_factor, $curve_factor_low])...\n";

            print "\n\tFixing Geometry (prox_factor = " . sprintf("%.4g", $prox_factor) . 
                ", curve_factor = [" . sprintf("%.4g", $curve_factor) . 
                ", " . sprintf("%.4g", $curve_factor_low) . "])...\n";

            if ($use_fix_factors) {
                $this_world_relaxed->update_neighbors(0);
                $N_curvefix = $this_world_relaxed->fix_curvature($curve_factor, $curve_factor_low); # inputs are in radians, High and Low angle thresholds. Model.c line 2419
                $N_proxfix = $this_world_relaxed->fix_proximity($prox_factor); # Model.c line 2311
                $this_world_relaxed->update_neighbors(0);
            }

            my @fluxons = $this_world_relaxed->fluxons;
            my $N_flux = scalar @fluxons;
            $N_vertices = $this_world_relaxed->fw_stats->{n};
            $delta = $N_proxfix + $N_curvefix;
            print "\t\tFluxons: $N_flux, Verts: $N_vertices, Proximity Fix: $N_proxfix, Curvature Fix: $N_curvefix, (delta: $delta)\n";
        }
        $first = 0;

        if (abs($delta) < (0.05*$N_vertices)) {
            $do_steps = int($do_steps * 2.0);
            $first=1;
            $delta = 10000;
        }

        print "\n\tRelaxing world for $do_steps steps to " . sprintf("%.4g", $relax_threshold) ."\% stiffness...\n\n";
        simple_relaxer($this_world_relaxed,0,$do_steps,{disp_n=>0, print_n=>50, render_opt=>{'dev'=>'qt'}});
        $did_steps += $do_steps;
        print("\n\n\n");


        $relax_threshold = $relax_threshold * 1.1;

       
        my $h = $this_world_relaxed->fw_stats;
        $stiff = $h->{f_av}/$h->{fs_av}*100;

        $round_stiff = sprintf("%.2f", $stiff);
        $stepnum = $did_steps;
        my $round_time = sprintf("%.2f", (clock_gettime()-$starttime));

        print("\tCumulative relaxation time: $round_time seconds, $stepnum steps\n");

        if ($stiff > 99){
            $broken = $broken + 1;
        } else {
            $broken = 0;
        }
        # print "\n \nSTIFFNESS IS $stiff, cycle = $cycle\n";
    
        if ($broken >= 2){
            open my $fhh, ">>", $timefile or die "Cannot open file: $!";
            # printf $fhh, "Success: 0, fluxons: %d, steps: %d, stiff: %f, n_out: %d", $N_actual, $stepnum, $stiff, $flen;
            print $fhh "n_want: $n_fluxons_wanted, n_actual: $N_actual, n_out: $flen, Success: 0, steps: $stepnum, stiff: $round_stiff";
            close $fhh;
            die "\n \n TOO MANY FLUXONS! Reduce N_flux.\n \n \n";

        }
    }
    print "\tRelaxation Complete in $stepnum Steps \n";
    return $this_world_relaxed;

}



1;