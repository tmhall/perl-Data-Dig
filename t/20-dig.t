use strict;
use warnings;

use Test::More tests => 7;

use Carp qw(confess);
use FindBin ();

use Data::Dig qw(dig);

use lib "$FindBin::Bin/lib";
use Local::Fixture::Record;

# What each step does depends on the value in hand at that step

subtest 'dig(object or class name, ...) returns' => sub {
    my $address  = Local::Fixture::Record->new( city     => 'Oakland' );
    my $customer = Local::Fixture::Record->new( address  => $address, unblessed_hash => { zip => '94612' } );
    my $order    = Local::Fixture::Record->new( customer => $customer );

    my @cases = (
        {   test_name         => 'each step is a method call',
            start             => $order,
            steps             => [qw(customer address city)],
            expected_returned => ['Oakland'],
        },
        {   test_name         => 'a class name as the start calls a class method',
            start             => 'Local::Fixture::Record',
            steps             => ['describe'],
            expected_returned => ['the Local::Fixture::Record class'],
        },
        {   test_name         => 'a string returned part-way is a class name for the next step',
            start             => $order,
            steps             => [qw(class_name describe)],
            expected_returned => ['the Local::Fixture::Record class'],
        },
        {   test_name         => 'an unblessed hash returned by a method is read by key',
            start             => $order,
            steps             => [qw(customer unblessed_hash zip)],
            expected_returned => ['94612'],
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

        my @returned = dig( $start, @$steps );

        is_deeply( \@returned, $expected_returned, $test_name );
    }
};

subtest 'dig(object or class name, ...) throws' => sub {
    my @cases = (
        {   test_name          => 'a blessed hash is never read by key, even a key it holds',
            start              => Local::Fixture::Record->new( customer => 'a customer' ),
            steps              => ['_customer'],
            expected_exception =>
                q{dig: step 1, '_customer': Can't locate object method "_customer" via package "Local::Fixture::Record"},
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
            dig( $start, @$steps );
            1;
        };
        my $error = $@;

        ok( !$lived, "$test_name: dies" );

        # croak reports the line that called dig, in this file; older Carp ends without a period
        like(
            $error,
            qr/\A \Q$expected_exception\E [ ] at [ ] \Q${\__FILE__}\E [ ] line [ ] \d+ \.? \n \z/x,
            "$test_name: says why"
        );
    }
};

subtest 'dig(unblessed HASH, ...) returns' => sub {
    my @cases = (
        {   test_name         => 'each step is a key',
            start             => { customer => { address => { city => 'Oakland' } } },
            steps             => [qw(customer address city)],
            expected_returned => ['Oakland'],
        },
        {   test_name         => 'an integer step is a key too',
            start             => { 0 => 'zero' },
            steps             => [0],
            expected_returned => ['zero'],
        },
        {   test_name         => 'a missing key part-way stops the walk',
            start             => { customer => {} },
            steps             => [qw(customer address city)],
            expected_returned => [],
        },
        {   test_name         => 'a key holding undef part-way stops the walk',
            start             => { customer => { address => undef } },
            steps             => [qw(customer address city)],
            expected_returned => [],
        },
        {   test_name         => 'a missing last key gives undef',
            start             => { customer => {} },
            steps             => [qw(customer address)],
            expected_returned => [undef],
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

        my @returned = dig( $start, @$steps );

        is_deeply( \@returned, $expected_returned, $test_name );
    }
};

subtest 'dig(unblessed HASH, ...) never autovivifies' => sub {
    plan tests => 1;

    my %order = ( customer => {} );
    dig( \%order, qw(customer address city) );

    is_deeply( \%order, { customer => {} }, 'walking through a missing key never autovivifies it' );
};

subtest 'dig(unblessed ARRAY, ...) returns' => sub {
    my @items = (    #
        { name => 'first' },
        { name => 'second' },
    );

    my @cases = (
        {   test_name         => 'an integer step is an index',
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

        my @returned = dig( $start, @$steps );

        is_deeply( \@returned, $expected_returned, $test_name );
    }
};

subtest 'dig(unblessed ARRAY, ...) throws' => sub {
    my @cases = (
        {   test_name          => 'a step that is not an integer',
            start              => [],
            steps              => ['name'],
            expected_exception => q{dig: step 1, 'name': not an array index, and the value is an unblessed ARRAY reference},
        },
        {   test_name          => 'a number that is not an integer',
            start              => [],
            steps              => ['1.5'],
            expected_exception => q{dig: step 1, '1.5': not an array index, and the value is an unblessed ARRAY reference},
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
            dig( $start, @$steps );
            1;
        };
        my $error = $@;

        ok( !$lived, "$test_name: dies" );

        # croak reports the line that called dig, in this file; older Carp ends without a period
        like(
            $error,
            qr/\A \Q$expected_exception\E [ ] at [ ] \Q${\__FILE__}\E [ ] line [ ] \d+ \.? \n \z/x,
            "$test_name: says why"
        );
    }
};

subtest 'dig(other reference, ...) throws' => sub {
    my @cases = (
        {   test_name          => 'a CODE reference',
            start              => { code_ref => sub {'ran'} },
            steps              => [qw(code_ref name)],
            expected_exception => q{dig: step 2, 'name': can't dig into an unblessed CODE reference},
        },
        {   test_name          => 'a SCALAR reference',
            start              => \'text',
            steps              => ['name'],
            expected_exception => q{dig: step 1, 'name': can't dig into an unblessed SCALAR reference},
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
            dig( $start, @$steps );
            1;
        };
        my $error = $@;

        ok( !$lived, "$test_name: dies" );

        # croak reports the line that called dig, in this file; older Carp ends without a period
        like(
            $error,
            qr/\A \Q$expected_exception\E [ ] at [ ] \Q${\__FILE__}\E [ ] line [ ] \d+ \.? \n \z/x,
            "$test_name: says why"
        );
    }
};
