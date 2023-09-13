# package ;
use File::Copy;

use File::Copy qw(move);
# use strict;
use File::Slurp;
our %config_box;
use Cwd 'abs_path';
use JSON;

our @EXPORT = qw(
    delete_lines
);
# use Exporter qw(import);
# use List::Util qw(max);
use PDL::AutoLoader;

use FindBin qw($RealBin);
use lib $RealBin;
our $config_box_filename;
$config_box_filename = "";
our %the_config;
our $start_path;
our $default_dir;

use File::Find;
use Exporter 'import';

use Config::IniFiles;
use File::HomeDir;
my $last_print = 0;
our $selected_section = "DEFAULT";
use warnings;
use Cwd;
our $vars_filename;
use Exporter 'import';  # Import the 'import' method from the Exporter module
use Data::Dumper;
use Carp qw(croak);
our $init_ran;
$init_ran = 0;


# ---- Combined Functions ----


# Initialize environment settings upon module import
# init_paths();
# set_all_base_envs();
# set_paths();

# 1/0;
# BEGIN {
# }

# require config_reader qw(get_configs);


# Makes sure the current directory is always in the path

sub calculate_directories {
(my $basedir, my $batch_name, my $print) = @_;

    # Calculate Directory Structure
    my $fluxdir =  "$basedir/fluxon-mhd";
        my $pipedir =  "$fluxdir/flux_pipe";
        my $pdldir =   "$fluxdir/pdl/PDL";

    my $datdir =   "$basedir/fluxon-data";
        my $magdir =   "$datdir/magnetograms";
        my $batchdir = "$datdir/batches/$batch_name";
            my $logfile = "$batchdir/pipe_log.txt";
    # set_all_base_envs();
    # set_env('FLUXPATH', $fluxdir, $print);
    # set_and_check_env_variable('PIPEPATH', $pipedir, $print);
    # set_and_check_env_variable('BATCHPATH', $batchdir, $print);
    # set_and_check_env_variable('DATAPATH', $datdir, $print);

    return ($pipedir, $pdldir, $datdir, $magdir, $batchdir, $logfile);
}


sub set_env {
    my ($key, $value, $RC_FILE_PATH, $verbose, $append) = @_;

    # Check for undefined values
    return unless defined $key;
    $value = '' unless defined $value;
    $append //= 0;  # Default to overwrite

    $RC_FILE_PATH = $the_config{'abs_rc_path'} unless defined $RC_FILE_PATH;
    $verbose = 0 unless defined $verbose;

    # Check and set or append to the environment variable
    if ($append && exists $ENV{$key}) {
        $ENV{$key} .= ":$value";
    } else {
        $ENV{$key} = $value;
    }

    if (defined $RC_FILE_PATH) {
        # Update the RC file
        delete_lines($RC_FILE_PATH, $key);

        if ($append) {
            append_file($RC_FILE_PATH, "export $key=\$${key}:$value\n");
        } else {
            append_file($RC_FILE_PATH, "export $key=$value\n");
        }
    }

    print "\tSet $key to $ENV{$key}\n" if $verbose;

    return $ENV{$key};
}


# Wrapper function to append to an environment variable
sub append_env {
    my ($key, $value, $RC_FILE_PATH, $verbose) = @_;
    return set_env($key, $value, $RC_FILE_PATH, $verbose, 1);
}

# Get an environment variable with a default value
sub get_env {
    my ($key, $default) = @_;
    return exists $ENV{$key} ? $ENV{$key} : $default;
}

# List all environment variables and their values
sub get_envs {
    my ($verbose, $print_all) = @_;
    $verbose //= 0;  # Default value for verbose
    $print_all //= 0;   # Default value for silent


    if ($verbose) {
        print "\nLoading Envs... Done!\n";
        if ($print_all){
            print "\nEnvironment Variables:\n~~~~~~~~~~~~~~~~~~~~~~~\n";
            print_all_envs();
        }
    }
    return \%ENV;  # Return a reference to %ENV

    # Dereference %ENV and return as a hash
    # my %env_hash = %ENV;
    # return %env_hash;
}

sub check_env_variable {
    my ($variable, $print) = @_;
    my $value = $ENV{$variable};
    if (defined $value) {
        if (defined $print) {
            if ($print) {
            print "\$$variable: \t$value\n";}}
        return $value;
    } else {
        print "\$$variable is not set\n";
        exit();
    }
}

# Pretty-print all environment variables
sub print_all_envs {
    # Find the length of the longest key for alignment
    my $max_key_length = 0;
    foreach my $key (keys %ENV) {
        $max_key_length = length($key) if length($key) > $max_key_length;
    }

    foreach my $key (sort keys %ENV) {
        my $value = $ENV{$key};
        if ($value =~ /:/) {
            my @vals = split /:/, $value;
            print "\n", $key, ' ' x ($max_key_length - length($key)), "  =  ", shift @vals, "\n";
            print ' ' x $max_key_length, "  >", $_, "\n" for @vals;
            print "\n";
        } else {
            printf "%*s = %s\n", $max_key_length, $key, $value;

            # print $key, ' ' x ($max_key_length - length($key)), "  =  ", $value, "\n";
        }
    }
}


# # Delete lines containing a specific string from a file
# sub delete_lines {
#     my ($original_file, $strings_to_delete, $temp_file) = @_;
#     $temp_file //= 'temp.txt';  # Default value for temp_file

#     # Convert a single string to an array reference
#     if (ref $strings_to_delete ne 'ARRAY') {
#         $strings_to_delete = [$strings_to_delete];
#     }

#     open my $file, '<', $original_file or die "Could not open $original_file: $!";
#     open my $temp, '>', $temp_file or die "Could not open $temp_file: $!";

#     while (<$file>) {
#         my $line = $_;
#         my $should_write = 1;

#         foreach my $string (@$strings_to_delete) {
#             if (index($line, $string) != -1) {
#                 $should_write = 0;
#                 last;
#             }
#         }

#         if ($should_write) {
#             print $temp $line;
#         }
#     }

#     my $x = close $file;
#     my $xx = close $temp;

#     unlink ($original_file) or die "Could not delete $original_file: $!";
#     move($temp_file, $original_file) or die "Could not rename $temp_file to $original_file: $!";
#     return;
# }

use File::Copy;

sub delete_lines {
    my ($original_file, $strings_to_delete, $temp_file) = @_;
    $temp_file //= 'temp.txt';  # Default value for temp_file

    # Validate input parameters
    unless (defined $original_file && defined $strings_to_delete) {
        print "Error: original_file and strings_to_delete must be provided.\n";
        return;
    }

    # Convert a single string to an array reference
    if (ref $strings_to_delete ne 'ARRAY') {
        $strings_to_delete = [$strings_to_delete];
    }

    # Check if original file exists
    unless (-e $original_file) {
        print "Error: $original_file does not exist.\n";
        return;
    }

    # Open original file
    open my $file, '<', $original_file or do {
        print "Could not open $original_file: $!\n";
        return;
    };

    # Open temporary file
    open my $temp, '>', $temp_file or do {
        print "Could not open $temp_file: $!\n";
        close $file;
        return;
    };

    while (<$file>) {
        my $line = $_;
        my $should_write = 1;

        foreach my $string (@$strings_to_delete) {
            if (manual_index($line, $string) != -1) {
                $should_write = 0;
                last;
            }
        }

        if ($should_write) {
            print $temp $line;
        }
    }



    unless (close $file) {
        print "Warning: Could not close $original_file properly: $!\n";
    }

    unless (close $temp) {
        print "Warning: Could not close $temp_file properly: $!\n";
    }

    unless (unlink $original_file) {
        print "Could not delete $original_file: $!\n";
        return;
    }

    unless (move($temp_file, $original_file)) {
        print "Could not rename $temp_file to $original_file: $!\n";
        return;
    }

    # print "Operation completed successfully.\n";
    return;
}

sub manual_index {
    my ($str, $substr) = @_;
    my $str_len = length($str);
    my $substr_len = length($substr);

    for my $i (0..($str_len - $substr_len)) {
        my $found = 1;
        for my $j (0..($substr_len - 1)) {
            if (substr($str, $i + $j, 1) ne substr($substr, $j, 1)) {
                $found = 0;
                last;
            }
        }
        return $i if $found;
    }

    return -1;
}


# Replace a line in the RC file
sub replace_in_rc_file {
    my ($key, $value, $RC_FILE_PATH) = @_;
    delete_lines($key, $value, $RC_FILE_PATH);
    open my $file, '>>', $RC_FILE_PATH or die "Could not open $RC_FILE_PATH: $!";
    print $file "export $key=$value\n";
    close $file;
}

# Append to a line in the RC file
sub append_to_rc_file {
    my ($key, $value, $RC_FILE_PATH) = @_;
    my $temp_file = 'temp.txt';
    open my $file, '<', $RC_FILE_PATH or die "Could not open $RC_FILE_PATH: $!";
    open my $temp, '>', $temp_file or die "Could not open $temp_file: $!";
    my $found = 0;
    while (<$file>) {
        if (index($_, "export $key=") > -1) {
            chomp;
            my $current_value = $_;
            $current_value =~ s/export $key=//;  # Remove the "export $key=" part to get the current value
            unless ($current_value =~ /\b\Q$value\E\b/) {  # Check if the value is already present
                print $temp "$_:$value\n";
            } else {
                print $temp "$_\n";  # Keep the line as is
            }
            $found = 1;
        } else {
            print $temp $_;
        }
    }
    close $file;
    close $temp;
    move($temp_file, $RC_FILE_PATH) or die "Could not rename $temp_file to $RC_FILE_PATH: $!";

    # If the key was not found, append it
    unless ($found) {
        open my $file, '>>', $RC_FILE_PATH or die "Could not open $RC_FILE_PATH: $!";
        print $file "export $key=$value\n";
        close $file;
    }
}


# List all environment variables and their values in sorted order
sub list_all_env {
    foreach my $key (sort keys %ENV) {
        my $value = $ENV{$key};
        print "$key \t\t= $value\n";
    }
    1;
}

# Add directories to INC arrays and environment variables
sub add_to_incs {
    my ($dir, @exclusions) = @_;


    # if (defined($dir)){
    #     print "\n\nAdding $dir to INC\n";
    # } else {
    #     print "Failed!!";
    # }

    find(sub {
        if (-d $File::Find::name) {
            # Skip excluded directories
            foreach my $exclusion (@exclusions) {
                return if $File::Find::name =~ /$exclusion/;
            }
            my $file_name = $File::Find::name;
            # print $file_name . "\n\n\n";
            push @INC, $file_name;
            push @PDLLIB, $file_name;
            # push @PDL_INC, $file_name;
            append_env('PDLLIB', $file_name, undef, 0);
            append_env('PERL5LIB', $file_name, undef, 0);

        }
    }, $dir);
    return 1;
}


# Set paths based on environment variables
sub set_paths {
    my ($do_plot) = @_;

    set_all_base_envs();


    $do_plot //= 0;  # Default to not plot
    my $root_directory = get_env('fl_prefix', undef);
    my @exclusions = ('/t', '.git', '_Inline', 'sandbox', 'blib', '_pycache__');


    if (defined $root_directory && $root_directory ne '') {
        add_to_incs($root_directory, @exclusions);
    } else {
        warn 'Environment variable fl_prefix is not set. Skipping.\n';
    }

    # print the lists of directories
    if ($do_plot) {
        print "\n\nINC has:\n ";
        print map { " $_\n" } @INC;
        print "--------------------------\n";

        # print "\nPDL_INC has:\n ";
        # print map { " $_\n" } @PDL_INC;
        # print "--------------------------\n";

        # print "\nPDLLIB has:\n ";
        # print map { " $_\n" } @PDLLIB;
        # print "--------------------------\n\n";

        # Print each command-line argument
        foreach my $arg (@ARGV) {
            print "Argument: $arg\n";
            }
        print "\n\n";
        }


    return 1;
}


# Add Perl paths based on environment variables
sub add_perl_paths {
    my $perl_path = get_env('PL_PREFIX', undef);
    if (defined $perl_path) {
        set_env('PERL_LOCAL_LIB_ROOT', $perl_path, undef, 0);
        set_env('PERL5LIB', "$perl_path/lib/perl5", undef, 0);
    } else {
        warn 'Environment variable PL_PREFIX is not set. Skipping.\n';
    }
    return 1;
}

# sub set_all_base_envs{
#     our %the_config;
#     our $start_path;
#     # Set the perl and flux paths
#     set_env('RC_PATH',      $the_config{'rc_path'},      $the_config{'abs_rc_path'});
#     set_env('ABS_RC_PATH',  $the_config{'abs_rc_path'},  $the_config{'abs_rc_path'});
#     set_env('PL_PREFIX',    $the_config{'pl_prefix'},    $the_config{'abs_rc_path'});
#     # set_env('fl_prefix', $start_path);
#     set_env('fl_prefix',    $the_config{'fl_prefix'},    $the_config{'abs_rc_path'});
#     set_env('WHICH_CONFIG', $the_config{'config_name'},  $the_config{'abs_rc_path'});
#     # print "AHAHAHAAHAHAHA";

#     return;
# }

# Set all basic environment variables
sub set_all_base_envs {
    # Set the perl and flux paths
    our %the_config;
    set_env('RC_PATH',      $the_config{'rc_path'},      $the_config{'abs_rc_path'});
    set_env('ABS_RC_PATH',  $the_config{'abs_rc_path'},  $the_config{'abs_rc_path'});
    set_env('PL_PREFIX',    $the_config{'pl_prefix'},    $the_config{'abs_rc_path'});
    set_env('fl_prefix',    $the_config{'fl_prefix'},    $the_config{'abs_rc_path'});
    set_env('WHICH_CONFIG', $the_config{'config_name'},  $the_config{'abs_rc_path'});
}


# Initialize paths and load the config file
sub init_paths {
    use Cwd;
    my $current_directory = cwd();
    our ($default_dir, $vars_filename, $config_box_filename);

    # Initialize config paths
    $default_dir = $ENV{'fl_prefix'} ? "$ENV{'fl_prefix'}/flux_pipe/config" : "flux_pipe/config";
    $vars_filename = "$default_dir/variables.json";
    $config_box_filename = "$default_dir/config.ini";

    # Load configs if they exist or find them otherwise
    if (!-e $config_box_filename){
        # use config_reader qw(find_config_ini);
        ($config_box_filename, $vars_filename) = find_config_ini();
    }
    # %the_config = get_configs();

    # print_hash(%the_config);

    return $config_box_filename, $vars_filename;
}

# ---- From config_reader.pm ----


##############################################################################
# Config File ################################################################


# Function to select config file
sub select_config_file {
    my ($filename, $section) = @_;
    my $vars;
    if (not defined $filename) {
        ($filename, $vars) = find_config_ini();
    }
    our $selected_section;
    $section //= $selected_section;
    open my $fh, '<', $filename or croak "Could not open config file: $filename";
    parse_config_file($fh, $section);
    close $fh;
    return;
}


sub find_config_ini {
    my ($start_dir) = @_;
    my @found_files;
    our $config_box_filename;
    our $vars_filename;
    our $start_path;
    # If no start directory is provided, find 'fluxon-mhd' in the current directory or its superdirectories
    unless (defined $start_dir) {
        my $current_dir = cwd();
        while ($current_dir ne '/') {
            if ($current_dir =~ /fluxon-mhd$/) {
                $start_dir = $current_dir;
                last;
            }
            # Move up one directory level
            $current_dir =~ s{/[^/]+$}{};
        }
        die "Could not find 'fluxon-mhd' directory" unless defined $start_dir;
        $start_path = $start_dir;
    }

    # print "start_dir: $start_dir->[0]\n";

    find(sub {
        return unless -f;  # Skip directories and other non-files
        return unless $_ eq 'config.ini';  # Look for "config.ini"
        push @found_files, $File::Find::name;
    }, $start_dir);


    find(sub {
        return unless -f;  # Skip directories and other non-files
        return unless $_ eq 'variables.json';  # Look for "config.ini"
        push @found_files, $File::Find::name;
    }, $start_dir);

    # print "\n\n\n";
    # print $start_dir . "\n";
    # print @found_files;

    if (scalar @found_files == 2) {
        $config_box_filename = $found_files[0];
        $vars_filename = $found_files[1];
        return $config_box_filename, $vars_filename;
    } else {
    croak "Could not locate either config.ini or variables.json";
    }
}

# Function to parse the config file
sub parse_config_file {
    my ($fh, $section) = @_;
    # print "\n\n\nTHIS IS BOGUS\n\n\n";
    our %config_box;
    # %config_box = get_all_sections($fh);

    my $current_section = ""; #$section;
    #This loads every section of the file into a hash
    # our %config_box;
    while (<$fh>) {
        chomp;
        next if /^\s*$/;
        next if /^\s*#/;
        if (/^\s*\[(.+)\]\s*$/) {
            # print "\n\n";
            $current_section = $1;
            $config_box{$current_section} = {} unless exists $config_box{$current_section};
        } elsif (/^\s*(\w+)\s*=\s*(.+)\s*$/) {
            my $key = lc $1;  # Convert the key to lowercase
            # print "Key: $key : " . $2 . "\n";
            $config_box{$current_section}{$key} = $2;
        }
    }

    croak "Section not found: $section" unless exists $config_box{$section};

    # Check if the 'DEFAULT' section exists
    if (exists $config_box{'DEFAULT'}) {
        # Iterate through each section in %config_box
        foreach my $section (keys %config_box) {
            # Skip the 'DEFAULT' section itself
            next if $section eq 'DEFAULT';

            # Debug: Print the current section
            # print "Merging section: $section\n";

            # Merge the current section with the 'DEFAULT' section
            %{$config_box{$section}} = (%{$config_box{'DEFAULT'}}, %{$config_box{$section}});
        }
    }

    $selected_section = $section;
    our %the_config;
    %the_config = %{$config_box{$section}};
    return %the_config; # Return hash reference
}



    # Import configs from DEFAULT and overwrite with the selected section
    # if ($section ne 'DEFAULT' && exists $config_box{'DEFAULT'}) {
    #     %{$config_box{$section}} = (%{$config_box{'DEFAULT'}}, %{$config_box{$section}});
    # }
    # Debug: Print the content of %config_box before merging
    # print "Before merging:\n";
    # print Dumper(\%config_box);

    # # Debug: Print the content of %config_box after merging
    # print "After merging:\n";
    # print Dumper(\%config_box);

# sub get_all_sections {
#     my ($fh) = @_;
#     my $current_section = ""; #$section;
#     #This loads every section of the file into a hash
#     # our %config_box;
#     while (<$fh>) {
#         chomp;
#         next if /^\s*$/;
#         next if /^\s*#/;
#         if (/^\s*\[(.+)\]\s*$/) {
#             $current_section = $1;
#             $config_box{$current_section} = {} unless exists $config_box{$current_section};
#         } elsif (/^\s*(\w+)\s*=\s*(.+)\s*$/) {
#             my $key = lc $1;  # Convert the key to lowercase
#             # print "Key: $key : " . $2 . "\n";
#             $config_box{$current_section}{$key} = $2;
#         }
#     }
#     return %config_box;  # Return hash reference
# }


# Function to print available sections
sub print_available_sections {
    print "Available sections: ", join(", ", keys %config_box), "\n";
    return;
}

# Function to update the current section
sub update_section {
    my $new_section = shift;
    defined $new_section ? select_config_file($config_box_filename, $new_section) : print_available_sections();
    return;
}

# # Function to print all configs
# sub print_all_configs {
#     my $section = shift // $selected_section;
#     our %the_config;
#     # croak "Section not found: $section" unless exists %the_config;
#     print "\n[$section]\n";
#     print "\t$_ \t=  $the_config{$_}\n" for sort keys $the_config;
#     print "\n";
#     return;
# }

# Function to print all configs
sub print_all_configs {
    my $section = shift // $selected_section;
    our %config_box;

    # Check if the section exists in the config hash
    unless (exists $config_box{$section}) {
        print "Section not found: $section\n";
        return;
    }

    print "\n[$section]\n";

    # Iterate through the keys in the given section and print them
    for my $key (sort keys %{ $config_box{$section} }) {
        print "\t$key \t=  $config_box{$section}{$key}\n";
    }

    print "\n";
    return;
}

# Function to get configs
sub get_configs {
    my ($should_print, $section) = @_;

    $should_print //= 0;  # Default to 0

    our $init_ran;
    if (not $init_ran){
        initialize_files();
    }
    if (defined $section) {
        update_section($section);
        print "Updated section: $section\n";
    } else {
        $section = $selected_section;
    }
    croak "Section not found: $section" unless exists $config_box{$section};  # Using hash syntax

    our %the_config;
    our %config_box;
    %the_config = %{ $config_box{$section} };

    if ($should_print) {print "\n(pdl) Configuration loaded!\n~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~\n";}

    if ($should_print && exists $the_config{'verbose'} && $the_config{'verbose'}) {  # Using arrow syntax
    # if ($should_print && exists $the_config{verbose} && $the_config{verbose}) {  # Added exists check
        if ($last_print ne $section) { print_all_configs($section); }
        $last_print = $section;
    }

    return \%the_config;  # Return hash reference
}

sub prep_array{
    my $str = shift;
    # Remove square brackets
    $str =~ s/[\[\]]//g;

    # Split string by comma and create an array
    my @array = split /,\s*/, $str;

    return \@array;
}

sub calculate_secondaries {

    our %the_config;
    our %config_box;
  # Using hash syntax
    # print $the_config{'rotations'};

    $the_config{'rotations'} = prep_array($the_config{'rotations'});
    $the_config{'fluxon_count'} = prep_array($the_config{'fluxon_count'});

    # Check if rotations and fluxon_count are defined before dereferencing
    if (defined $the_config{'rotations'} && defined $the_config{'fluxon_count'}) {
        $the_config{'n_jobs'} = scalar(@{$the_config{'rotations'}}) * scalar(@{$the_config{'fluxon_count'}});
    } else {
        warn "Either rotations or fluxon_count is undefined. Cannot calculate n_jobs.";
    }

    my $rc_path = $the_config{'rc_path'};
    if ($rc_path =~ /^~\//) {
        my $home = File::HomeDir->my_home;
        $rc_path =~ s/^~/$home/;
    }

    my $abs_rc_path = abs_path($rc_path);
    $the_config{'abs_rc_path'} = $abs_rc_path;

    # Concatenate paths
    use File::Spec;
    $the_config{'run_script'} = File::Spec->catfile($the_config{'fl_prefix'}, $the_config{'run_script'});

    $the_config{'section_name'} = $selected_section;
    my $section = $selected_section;
    # print %the_config;
    # print "\n\n\n";
    # print $config_box{$section};
    $config_box{$section} = \%the_config;
    my $a = 1;
}

sub print_hash {
    my $hash = shift;

    use Data::Dumper;
    $Data::Dumper::Sortkeys = 1;
    print "HASH Data: " . Dumper($hash);
    return;
}


##############################################################################
# Variables File #############################################################

# Helper function to read JSON data from a file
sub read_json_file {
    my $filename = shift;
    open my $fh, '<', $filename or croak "Could not open file '$filename' $!";
    my $json_text = do { local $/; <$fh> };
    close $fh;
    return from_json($json_text);
}

# Helper function to write JSON data to a file
sub write_json_file {
    my ($data, $filename) = @_;
    $filename //= $vars_filename;  # Use $vars_filename if $filename is not provided
    open(my $fh, '>', $filename) or croak "Could not open file '$filename': $!";
    print $fh to_json($data);
    close $fh;
    return;
}

# Helper function to ensure JSON file exists
sub ensure_json_file_exists {
    write_json_file({}, $vars_filename) unless -e $vars_filename;
    return;
}

# Function to select variables file
sub select_vars_file {
    $vars_filename = shift;
    ensure_json_file_exists();
    return;
}

# Function to delete all variables from JSON file
sub delete_all_vars {
    my $should_print = shift // 0;  # Default value set to 0
    # Write an empty JSON object to the file
    write_json_file({}, $vars_filename);  # Note the addition of $vars_filename
    print "\nAll variables have been deleted from the JSON file.\n" if $should_print;
    return;
}

# Function to set a variable
sub set_variable {
    my ($var_name, $new_value) = @_;
    ensure_json_file_exists();
    my $data = read_json_file($vars_filename);
    $data->{$var_name} = $new_value;
    write_json_file($data, $vars_filename);
    return $new_value;
}

# Function to get a variable
sub get_variable {
    my ($var_name) = @_;
    ensure_json_file_exists();
    my $data = read_json_file($vars_filename);
    if (!exists $data->{$var_name}) {
        croak "Variable not found: $var_name";
    }
    return $data->{$var_name};
}

# Function to print all variables
sub print_all_variables {
    my $data = shift;
    print "\nAll variables from JSON file:\n\n";

    if (%$data) {
        my $max_key_length = max(map { length } keys %$data);
        for my $key (sort keys %$data) {
            printf "\t%-*s : %s\n", $max_key_length, $key, $data->{$key};
        }
    } else {
        print "\tNo variables found.\n";
    }
    print "\n";
    return;
}

# Function to get variable values from JSON file
sub get_vars {
    my $should_print = shift // 0;  # Default value set to 0
    ensure_json_file_exists();
    my $data = read_json_file($vars_filename);

    # Access the configs hash
    my $configs = get_configs();  # Note that it's a scalar now

    # Check if 'verbose' is true and print accordingly
    print_all_variables($data) if $should_print && $the_config{'verbose'};

    return $data;
}

##############################################################################
# Helper Functions

# Function to initialize default files
sub initialize_files {

    my $verb = shift // 0;
    our ($config_box_filename, $vars_filename);

    if (not -e $config_box_filename or not -e $vars_filename){
        ($config_box_filename, $vars_filename) = init_paths();
    }

    if (-e $config_box_filename) {
        # First, load the DEFAULT section to get CONFIG_NAME
        select_config_file($config_box_filename, 'DEFAULT2');
        my $config_box_name = $config_box{'DEFAULT2'}{'config_name'} // 'DEFAULT2';  # Use 'DEFAULT' if CONFIG_NAME is not set

        # Now, load the section named by CONFIG_NAME
        if (exists $config_box{$config_box_name}) {
            update_section($config_box_name);
        } else {
            print "Section '$config_box_name' not found. Available sections are: ", join(", ", keys %config_box), "\n";
        }
    } else {
        print "Please select the config file using 'select_config_file'.\n";
    }
    calculate_secondaries();
    select_vars_file($vars_filename);

    our $init_ran;
    $init_ran = 1;

    ($configs, $vars, $envs) = get_all($verb);


    return ($configs, $vars, $envs);
}

sub get_all {
    my $verb = shift // 0;
    if (not $init_ran) {
        ($configs, $vars, $envs) = initialize_files($verb);
        return ($configs, $vars, $envs);
    }
    my $envs    = get_envs($verb, $verb);
    my $configs = get_configs($verb);
    my $vars    = get_vars($verb);



    return ($configs, $vars, $envs);
    }

# Simplified initialization to set up everything
sub initialize_all {
    my ($verbose) = @_;

    # 1. Load Configuration File
    my ($configs, $vars, $envs) = initialize_files($verbose);

    # 2. Set fl_prefix based on configuration data
    if (exists $configs{'fl_prefix'}) {
        set_env('fl_prefix', $configs{'fl_prefix'});
    }

    # 3. Initialize Environment Variables and Paths
    set_paths();
    # set_paths();

    return ($configs, $vars, $envs);
}



##############################################################################

if ($0 eq __FILE__) {

    my ($configs, $vars, $envs) = initialize_all(0);

    my $a = 1;
    # print_hash($envs);

    # print_hash($configs);
    # print_hash($vars);
    # print_hash($envs);
    # Call the initialization function at the end

    # At the end of your Perl file

    # This block will only run if the file is called directly

    my $verb = 0;
    if ($verb) {print "\n\nThis file is being run directly.\n";}


    # get_all();
    # get_configs(undef, $verb);
    # set_variable("Testy", 125);
    # set_variable("Variable", 100);

    # my $configs = get_configs("Test_Config");  # Note the % instead of $
    # my $configs = get_configs(undef, $verb);
    # delete_all_vars($verb);
    # my $vars = get_vars($verb);

    ## Useful Functions
    # set_variable("key", "value");
    # my $vars = get_vars();
    # my configs = get_configs("Section Name");
    # delete_all_vars();

    # print($vars->{"Testy"} . "\n");

    # my $key = "batch_name";
    # print $key . $configs{$key} . "\n";  # Now this should work

    # # # To get a specific config value
    # my $key = "batch_name";
    # my $val = $configs->{$key};
    # print "$key: $val\n";
    }

1;


# set_paths(0);
# list_all_env();
# Main code for testing
# use

# use config_reader;  # Note: You don't need to specify get_configs here
# init_paths(1);

# if ($0 eq __FILE__) {
# use config_reader;
    # init_paths();
# $config_box_filename, $vars_filename = init_paths();
# my %the_config = config_reader::get_configs(0, "Test_Config");
# print $config_box_filename, "\n";
# print $vars_filename, "\n";

# Now you can use config_reader

# # Main code for testing
# my %the_config = config_reader::get_configs();  # Fully qualify the function name
# my $RC_FILE_PATH = $the_config{'abs_rc_path'};
# set_env('TEST_KEY', 'TEST_VALUE', $RC_FILE_PATH, 1);



# my $RC_FILE_PATH = $the_config{'abs_rc_path'};
# set_env('TEST_KEY', 'TEST_VALUE', $RC_FILE_PATH, 1);
# }

1;
