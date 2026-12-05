package Local::Test;

# Test helpers for Data::Dig, each imported by name. An outcome is what a
# call did, in list context, as one structure to compare with is_deeply:
# [ returned => @values ] or [ died => $message ]

use strict;
use warnings;

BEGIN {
    our @EXPORT_OK = qw(outcome_is outcome_of);
}

use Exporter 5.57 qw(import);
use Carp qw(confess);
use Test::More;

# One case: calls function( start, @steps ) and compares its outcome
sub outcome_is {
    my %case = @_;

    my $function  = delete $case{function}  or confess 'function is required';
    my $test_name = delete $case{test_name} or confess 'test_name is required';
    my $steps     = delete $case{steps}     or confess 'steps is required';
    my $expected  = delete $case{expected}  or confess 'expected is required';

    confess 'start is required' if !exists $case{start};
    my $start = delete $case{start};

    confess "Unrecognized keys: @{[ keys %case ]}" if keys %case;

    local $Test::Builder::Level = $Test::Builder::Level + 1;

    return is_deeply( outcome_of( sub { $function->( $start, @$steps ) } ), $expected, $test_name );
}

# A message reported at the file that calls outcome_of, where the code ran,
# has its location removed, so an expectation is the exact message; one
# reported anywhere else keeps it, and fails the comparison
sub outcome_of {
    my ($code) = @_;

    my ( undef, $calling_file ) = caller;
    my @returned;

    my $lived = eval {
        @returned = $code->();
        1;
    };

    my $error = $@;

    if ( !$lived && !ref $error ) {
        $error =~ s/ [ ] at [ ] \Q$calling_file\E [ ] line [ ] \d+ \.? \n \z //x;    # older Carp ends without a period
    }

    my $outcome = $lived ? [ returned => @returned ] : [ died => $error ];

    return $outcome;
}

1;
