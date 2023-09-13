##############################################################################
# Environment Variables


# sub set_env {
#     my ($key, $value, $RC_FILE_PATH, $verbose) = @_;

#     # Check and set the environment variable
#     if (!exists $ENV{$key} || $ENV{$key} ne $value) {
#         delete_lines($RC_FILE_PATH, $key);
#         $ENV{$key} = $value;

#         # Append to the RC file
#         append_file($RC_FILE_PATH, "export $key=$value\n");

#         if ($verbose) {
#             print "\tSet $key to $ENV{$key}\n";
#         }
#     }
#     return $ENV{$key};
# }

# Get an environment variable with a default value






sub get_env {
    my ($key, $default) = @_;
    return exists $ENV{$key} ? $ENV{$key} : $default;
}

sub set_env {
    my ($key, $value, $RC_FILE_PATH, $verbose) = @_;
    # print $key, $value, $RC_FILE_PATH, $verbose;

    # Check for undefined values
    return unless defined $key;
    $value = '' unless defined $value;

    $RC_FILE_PATH = $the_config{'abs_rc_path'} unless defined $RC_FILE_PATH;
    $verbose = 0 unless defined $verbose;

    # Check and set the environment variable
    if (!exists $ENV{$key} || $ENV{$key} ne $value) {
        $ENV{$key} = $value;

        if (defined $RC_FILE_PATH) {
            # Append to the RC file
            delete_lines($RC_FILE_PATH, $key);
            append_file($RC_FILE_PATH, "export $key=$value\n");
        }

        if ($verbose) {
            print "\tSet $key to $ENV{$key}\n";
        }
    }
    return $ENV{$key};
}







=head2 set_env_variable

Sets an environment variable to a given value.

=cut

sub set_env_variable {
    my ($variable, $value) = @_;
    $ENV{$variable} = $value;
    return $ENV{$variable};
}


sub append_env_value {
    my ($variable, $value) = @_;
    $ENV{$variable} .= $value .":";
    return $ENV{$variable};
}

=head2 get_env_variable

Gets the value of an environment variable.

=cut

sub get_env_variable {
    my ($variable) = @_;
    return $ENV{$variable};
}

=head2 check_env_variable

Checks if an environment variable is set and optionally prints its value.

=cut

# sub check_env_variable {
#     my ($variable, $print) = @_;
#     my $value = $ENV{$variable};
#     if (defined $value) {
#         if (defined $print) {
#             if ($print) {
#             print "\$$variable: \t$value\n";}}
#         return $value;
#     } else {
#         print "\$$variable is not set\n";
#         exit();
#     }
# }

=head2 set_and_check_env_variable

Sets an environment variable and then checks if it is set.

=cut

sub set_and_check_env_variable {
    my ($variable, $value, $print) = @_;
    set_env_variable($variable, $value);
    return check_env_variable($variable, $print);
    # return $value;
}

