use strict;
use warnings;

use Test::More tests => 4;

use FindBin ();

use Data::Dig qw(dig);

use lib "$FindBin::Bin/lib";
use Local::Fixture::Record;
use Local::Test qw(outcome_is);

# What each step does depends on the value in hand at that step

subtest 'dig(object or class name, ...)' => sub {
    my $address  = Local::Fixture::Record->new( city     => 'Oakland' );
    my $customer = Local::Fixture::Record->new( address  => $address, data => { zip => '94612' } );
    my $order    = Local::Fixture::Record->new( customer => $customer );

    my @cases = (
        {   test_name => 'each step is a method call',
            start     => $order,
            steps     => [qw(customer address city)],
            expected  => [ returned => 'Oakland' ],
        },
        {   test_name => 'a class name as the start calls a class method',
            start     => 'Local::Fixture::Record',
            steps     => ['describe'],
            expected  => [ returned => 'the Local::Fixture::Record class' ],
        },
        {   test_name => 'a string returned part-way is a class name for the next step',
            start     => $order,
            steps     => [qw(class_name describe)],
            expected  => [ returned => 'the Local::Fixture::Record class' ],
        },
        {   test_name => 'an unblessed hash returned by a method is read by key',
            start     => $order,
            steps     => [qw(customer data zip)],
            expected  => [ returned => '94612' ],
        },
        {   test_name => 'a blessed hash is never read by key',
            start     => $order,
            steps     => [qw(customer address zip)],
            expected  => [ died => q{dig: step 3, 'zip': Can't locate object method "zip" via package "Local::Fixture::Record"} ],
        },
    );

    plan tests => scalar @cases;

    outcome_is( function => \&dig, %$_ ) for @cases;
};

subtest 'dig(unblessed HASH, ...)' => sub {
    my @cases = (
        {   test_name => 'each step is a key',
            start     => { customer => { address => { city => 'Oakland' } } },
            steps     => [qw(customer address city)],
            expected  => [ returned => 'Oakland' ],
        },
        {   test_name => 'an integer step is a key too',
            start     => { 0 => 'zero' },
            steps     => [0],
            expected  => [ returned => 'zero' ],
        },
        {   test_name => 'a missing key part-way stops the walk',
            start     => { customer => {} },
            steps     => [qw(customer address city)],
            expected  => ['returned'],
        },
        {   test_name => 'a key holding undef part-way stops the walk',
            start     => { customer => { address => undef } },
            steps     => [qw(customer address city)],
            expected  => ['returned'],
        },
        {   test_name => 'a missing last key gives undef',
            start     => { customer => {} },
            steps     => [qw(customer address)],
            expected  => [ returned => undef ],
        },
    );

    plan tests => 1 + @cases;

    outcome_is( function => \&dig, %$_ ) for @cases;

    my $order = { customer => {} };
    dig( $order, qw(customer address city) );
    is_deeply( $order, { customer => {} }, 'walking through a missing key never autovivifies it' );
};

subtest 'dig(unblessed ARRAY, ...)' => sub {
    my $items = [ { name => 'first' }, { name => 'second' } ];

    my @cases = (
        {   test_name => 'an integer step is an index',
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
        {   test_name => 'a step that is not an integer croaks',
            start     => $items,
            steps     => ['name'],
            expected  => [ died => q{dig: step 1, 'name': not an array index, and the value is an unblessed ARRAY reference}, ],
        },
        {   test_name => 'a number that is not an integer croaks',
            start     => $items,
            steps     => ['1.5'],
            expected  => [ died => q{dig: step 1, '1.5': not an array index, and the value is an unblessed ARRAY reference}, ],
        },
    );

    plan tests => scalar @cases;

    outcome_is( function => \&dig, %$_ ) for @cases;
};

subtest 'dig(other reference, ...)' => sub {
    my @cases = (
        {   test_name => 'a CODE reference croaks',
            start     => { run => sub {'ran'} },
            steps     => [qw(run name)],
            expected  => [ died => q{dig: step 2, 'name': can't dig into an unblessed CODE reference} ],
        },
        {   test_name => 'a SCALAR reference croaks',
            start     => \'text',
            steps     => ['name'],
            expected  => [ died => q{dig: step 1, 'name': can't dig into an unblessed SCALAR reference} ],
        },
    );

    plan tests => scalar @cases;

    outcome_is( function => \&dig, %$_ ) for @cases;
};
