use warnings;
use PDL::Transform;
use PDL::NiceSlice;
use PDL::AutoLoader;
use PDL;
use File::Path;
use Flux;
$datpath = "/Users/cgilbert/vscode/fluxons/fluxon-extra";
push(@PDLLIB,"+/Users/cgilbert/vscode/fluxons/fluxon-mhd/pdl/PDL");
push(@PDLLIB, "+$datpath");
push(@INC, "$datpath");

$pi = 3.14159265358;
$method_name = "None";

sub fibonacci_spiral {
    # Written by Gilly with significant help and advice from Leo Brosius (alexandra.leontire.brosius@gmail.com)
    $i = shift;
    $n_points = shift;
    $method_name = "fibonacci";
    # Make a bunch of equi-spaced fluxon footpoints (Fibonacchi Lattice Method)
    $goldenRatio = (1 + 5**0.5)/2;

    # Create a footpoint
    $Phi =  2 * $pi * $i / $goldenRatio;                 #phi (Radians),   0   ->  2pi
    $theta =  acos(1 - 2*($i+0.5)/(($n_points+2))) - $pi/2;  #theta   (Radians), -pi/2 ->  pi/2
    $open_field = pdl($Phi, $theta, 0);
    return $open_field;
    }

sub transform_footpoint {
    $open_field = shift;

    my $deg2rad = !t_spherical() x t_scale([$pi/180,$pi/180, 1]);
    my $rad2deg = !t_spherical() x t_scale([180/$pi,180/$pi, 1]);
    my $same    = !t_spherical() x t_scale([1      ,1      , 1]);

    # Put it in 4 dims so there are n radial points
    $open_field = $open_field->(:,*$n_rad_points)->copy;

    # Make the radial points go from 1 - n in R  (reverse the order here "randomly" to change the polarity)
    $open_field->((2)) .= xvals($n_rad_points)+1;

    # Transform between radians and degrees (or keep the same)
    $open_field_mod = $open_field->apply($same);
    return $open_field_mod;
    }

sub emit_footpoints {
    @output_list = shift;
    # Emit the angles to a text file
    open $fh, '>', 'angles_2.txt' or die "Could not open the file: $!";
    print $fh "$method_name\n";
    for my $rw (@output_list) {
        # print "$rw\n";
        print $fh "$rw\n";}
    close $fh;
    }

sub save_the_world {
    $world = shift;
    $name = shift || 0;
    ## Save this initial world state
    print "\n**Saving the World...";
    if ($name) {
        $world_out_dir = "$datpath/menagerie/$name";
    } else {
        $world_out_dir = "$datpath/menagerie";    
    }
    
    if (! -d $world_out_dir ) {mkpath($world_out_dir) or die "Failed to create directory: $world_out_dir $!\n";}

    if ($name) {
        $world_out_path = "$world_out_dir/$method_name\_$name.flux";
    } else {
        $world_out_path = "$world_out_dir/$method_name.flux";

    }

    $world->write_world($world_out_path);
    print "Done!";
    return $world_out_path;
    }

sub sphere_tile {
    print("Generating a monopolar sun...");
    $n_points = shift || 125;
    $n_rad_points = shift || 3;
    $name = shift || 0;

    @output_list = ();
    @open_fields = ();
    $world = ();

    # # Generate the footpoints
    for $i (1..($n_points+1)) {
      # Make the line
      $open_field     = fibonacci_spiral($i,  $n_points);
      $open_field_mod = transform_footpoint($open_field);
      # Add the line to the output_lists
      push(@output_list, $open_field    ->copy);
      push(@open_fields, $open_field_mod->copy);
    }
    emit_footpoints(@output_list);
    $world = make_world(@open_fields, {rmax=>28}); # need additional command
    $world = str2world($world);
    $world_out_path = save_the_world($world, $name);
    print "Done!\n";
    return ($world, $world_out_path);
} 
    
# # Create the Monopole World

if ($0 eq __FILE__) {
    # Code to run when the script is called directly goes here...
    # This block will not be executed when the script is imported.
    sphere_tile(200, 30);   
    # create_monopole();
    print ", press ENTER to exit...\n";
    <STDIN>;  # Wait for user input
}


1;



  # Print the World
  # p $world;  
  # ($xmin_i,$xmax_i,$ymin_i,$ymax_i,$zmin_i,$zmax_i) = (-4, 4, -4, 4, -4, 4);
  # $range_i = [$xmin_i,$xmax_i,$ymin_i,$ymax_i,$zmin_i,$zmax_i];
  # $window1=gpwin('qt',size=>[9,9],dashed=>0, title=>'Monopole World');
  # $world->render( {'window'=>$window1, range=>$range_i});