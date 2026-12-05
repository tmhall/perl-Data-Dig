use strict;
use warnings;

use Test::More tests => 4;

use Carp qw(confess);
use FindBin ();

use Data::Dig qw(dig_m);

use lib "$FindBin::Bin/lib";
use Local::Fixture::BlessedArray;
use Local::Fixture::OverloadsArrayDeref;
use Local::Fixture::Record;

# What each step does depends only on the step

subtest 'dig_m(..., integer step, ...) returns' => sub {
    my @items = (    #
        Local::Fixture::Record->new( name => 'first' ),
        Local::Fixture::Record->new( name => 'second' ),
    );

    my @cases = (
        {   test_name         => 'an index into an array reference',
            start             => \@items,
            steps             => [qw(1 name)],
            expected_returned => ['second'],
        },
        {   test_name         => 'a negative index counts from the end',
            start             => \@items,
            steps             => [qw(-2 name)],
            expected_returned => ['first'],
        },
        {   test_name         => 'an index past the end part-way stops the walk',
            start             => \@items,
            steps             => [qw(5 name)],
            expected_returned => [],
        },
        {   test_name         => 'an index past the end as the last step gives undef',
            start             => \@items,
            steps             => [5],
            expected_returned => [undef],
        },
        {   test_name         => 'an index into a blessed array',
            start             => Local::Fixture::BlessedArray->new( 'a', 'b' ),
            steps             => [1],
            expected_returned => ['b'],
        },
        {   test_name         => 'an index into an object that overloads @{}',
            start             => Local::Fixture::OverloadsArrayDeref->new( array_ref => [ 'a', 'b' ] ),
            steps             => [0],
            expected_returned => ['a'],
        },
    );

    plan tests => scalar @cases;

    for my $case (@cases) {
        my $test_name         = delete $case->{test_name};
        my $start             = delete $case->{start};
        my $steps             = delete $case->{steps};
        my $expected_returned = delete $case->{expected_returned};

        if ( my @unrecognized_keys = sort keys %$case ) {
            confess "Unrecognized keys: @unrecognized_keys";
        }

        my @returned = dig_m( $start, @$steps );

        is_deeply( \@returned, $expected_returned, $test_name );
    }
};

subtest 'dig_m(..., integer step, ...) throws' => sub {
    my @cases = (
        {   test_name          => 'an index into an unblessed hash',
            start              => { 0 => 'zero' },
            steps              => [0],
            expected_exception => q{dig_m: step 1, '0': Not an ARRAY reference},
        },
        {   test_name          => 'an index into a hash-based object',
            start              => Local::Fixture::Record->new,
            steps              => [0],
            expected_exception => q{dig_m: step 1, '0': Not an ARRAY reference},
        },
        {   test_name          => 'an index into a string',
            start              => 'Local::Fixture::Record',
            steps              => [0],
            expected_exception =>
                q{dig_m: step 1, '0': Can't use string ("Local::Fixture::Record") as an ARRAY ref while "strict refs" in use},
        },
    );

    plan tests => 2 * @cases;

    for my $case (@cases) {
        my $test_name          = delete $case->{test_name};
        my $start              = delete $case->{start};
        my $steps              = delete $case->{steps};
        my $expected_exception = delete $case->{expected_exception};

        if ( my @unrecognized_keys = sort keys %$case ) {
            confess "Unrecognized keys: @unrecognized_keys";
        }

        my $lived = eval {
            dig_m( $start, @$steps );
            1;
        };
        my $error = $@;

        ok( !$lived, "$test_name: dies" );

        # croak reports the line that called dig_m, in this file; older Carp ends without a period
        like(
            $error,
            qr/\A \Q$expected_exception\E [ ] at [ ] \Q${\__FILE__}\E [ ] line [ ] \d+ \.? \n \z/x,
            "$test_name: says why"
        );
    }
};

subtest 'dig_m(..., other step, ...) returns' => sub {
    my @cases = (
        {   test_name         => 'each step is a method call',
            start             => Local::Fixture::Record->new( customer => Local::Fixture::Record->new( city => 'Oakland' ) ),
            steps             => [qw(customer city)],
            expected_returned => ['Oakland'],
        },
        {   test_name         => 'a class name as the start calls a class method',
            start             => 'Local::Fixture::Record',
            steps             => ['describe'],
            expected_returned => ['the Local::Fixture::Record class'],
        },

        # Indexing would numify the step to 0 and return 'a'
        {   test_name         => 'a step that is not an integer is a method call, even on a blessed array',
            start             => Local::Fixture::BlessedArray->new( 'a', 'b' ),
            steps             => ['second_element'],
            expected_returned => ['b'],
        },
    );

    plan tests => scalar @cases;

    for my $case (@cases) {
        my $test_name         = delete $case->{test_name};
        my $start             = delete $case->{start};
        my $steps             = delete $case->{steps};
        my $expected_returned = delete $case->{expected_returned};

        if ( my @unrecognized_keys = sort keys %$case ) {
            confess "Unrecognized keys: @unrecognized_keys";
        }

        my @returned = dig_m( $start, @$steps );

        is_deeply( \@returned, $expected_returned, $test_name );
    }
};

subtest 'dig_m(..., other step, ...) throws' => sub {
    my @cases = (
        {   test_name          => 'a method call on an unblessed hash',
            start              => Local::Fixture::Record->new( unblessed_hash => { zip => '94612' } ),
            steps              => [qw(unblessed_hash zip)],
            expected_exception => q{dig_m: step 2, 'zip': Can't call method "zip" on unblessed reference},
        },
        {   test_name          => 'a method call on an unblessed array',
            start              => [],
            steps              => ['name'],
            expected_exception => q{dig_m: step 1, 'name': Can't call method "name" on unblessed reference},
        },
    );

    plan tests => 2 * @cases;

    for my $case (@cases) {
        my $test_name          = delete $case->{test_name};
        my $start              = delete $case->{start};
        my $steps              = delete $case->{steps};
        my $expected_exception = delete $case->{expected_exception};

        if ( my @unrecognized_keys = sort keys %$case ) {
            confess "Unrecognized keys: @unrecognized_keys";
        }

        my $lived = eval {
            dig_m( $start, @$steps );
            1;
        };
        my $error = $@;

        ok( !$lived, "$test_name: dies" );

        # croak reports the line that called dig_m, in this file; older Carp ends without a period
        like(
            $error,
            qr/\A \Q$expected_exception\E [ ] at [ ] \Q${\__FILE__}\E [ ] line [ ] \d+ \.? \n \z/x,
            "$test_name: says why"
        );
    }
};
