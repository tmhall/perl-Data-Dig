use strict;
use warnings;

use Test::More tests => 2;

use FindBin ();

use Data::Dig qw(dig_m);

use lib "$FindBin::Bin/lib";
use Local::Fixture::Listish;
use Local::Fixture::Pair;
use Local::Fixture::Record;
use Local::Test qw(outcome_is);

# What each step does depends only on the step

subtest 'dig_m(..., integer step, ...)' => sub {
    my $items = [ Local::Fixture::Record->new( name => 'first' ), Local::Fixture::Record->new( name => 'second' ) ];

    my @cases = (
        {   test_name => 'an index into an array reference',
            start     => $items,
            steps     => [qw(1 name)],
            expected  => [ returned => 'second' ],
        },
        {   test_name => 'a negative index counts from the end',
            start     => $items,
            steps     => [qw(-2 name)],
            expected  => [ returned => 'first' ],
        },
        {   test_name => 'an index past the end part-way stops the walk',
            start     => $items,
            steps     => [qw(5 name)],
            expected  => ['returned'],
        },
        {   test_name => 'an index into an array-based object',
            start     => Local::Fixture::Pair->new( 'color', 'blue' ),
            steps     => [1],
            expected  => [ returned => 'blue' ],
        },
        {   test_name => 'an index into an object that overloads @{}',
            start     => Local::Fixture::Listish->new( 'a', 'b' ),
            steps     => [0],
            expected  => [ returned => 'a' ],
        },
        {   test_name => 'an index into an unblessed hash throws',
            start     => { 0 => 'zero' },
            steps     => [0],
            expected  => [ died => q{dig_m: step 1, '0': Not an ARRAY reference} ],
        },
        {   test_name => 'an index into a hash-based object throws',
            start     => Local::Fixture::Record->new,
            steps     => [0],
            expected  => [ died => q{dig_m: step 1, '0': Not an ARRAY reference} ],
        },
        {   test_name => 'an index into a string throws',
            start     => 'Local::Fixture::Record',
            steps     => [0],
            expected  => [
                died =>
                    q{dig_m: step 1, '0': Can't use string ("Local::Fixture::Record") as an ARRAY ref while "strict refs" in use},
            ],
        },
    );

    plan tests => scalar @cases;

    outcome_is( function => \&dig_m, %$_ ) for @cases;
};

subtest 'dig_m(..., other step, ...)' => sub {
    my $customer = Local::Fixture::Record->new( data => { zip => '94612' } );

    my @cases = (
        {   test_name => 'each step is a method call',
            start     => Local::Fixture::Record->new( customer => Local::Fixture::Record->new( city => 'Oakland' ) ),
            steps     => [qw(customer city)],
            expected  => [ returned => 'Oakland' ],
        },
        {   test_name => 'a class name as the start calls a class method',
            start     => 'Local::Fixture::Record',
            steps     => ['describe'],
            expected  => [ returned => 'the Local::Fixture::Record class' ],
        },
        {   test_name => 'an array-based object is called, not indexed',
            start     => Local::Fixture::Pair->new( 'color', 'blue' ),
            steps     => ['value'],
            expected  => [ returned => 'blue' ],
        },
        {   test_name => 'a method call on an unblessed hash throws',
            start     => $customer,
            steps     => [qw(data zip)],
            expected  => [ died => q{dig_m: step 2, 'zip': Can't call method "zip" on unblessed reference} ],
        },
        {   test_name => 'a method call on an unblessed array throws',
            start     => [],
            steps     => ['name'],
            expected  => [ died => q{dig_m: step 1, 'name': Can't call method "name" on unblessed reference} ],
        },
    );

    plan tests => scalar @cases;

    outcome_is( function => \&dig_m, %$_ ) for @cases;
};
