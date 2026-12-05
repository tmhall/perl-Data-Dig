use strict;
use warnings;

use Test::More tests => 2;

use FindBin ();

use Data::Dig qw(dig_m);

use lib "$FindBin::Bin/lib";
use Local::Outcome qw(outcome_is);
use Local::Record;

# What each step does depends only on the step

subtest 'dig_m(..., integer step, ...)' => sub {
    my $items = [ Local::Record->new( name => 'first' ), Local::Record->new( name => 'second' ) ];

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
            start     => Local::Pair->new( 'color', 'blue' ),
            steps     => [1],
            expected  => [ returned => 'blue' ],
        },
        {   test_name => 'an index into an object that overloads @{}',
            start     => Local::Listish->new( 'a', 'b' ),
            steps     => [0],
            expected  => [ returned => 'a' ],
        },
        {   test_name => 'an index into an unblessed hash throws',
            start     => { 0 => 'zero' },
            steps     => [0],
            expected  => [ died => q{dig_m: step 1, '0': Not an ARRAY reference} ],
        },
        {   test_name => 'an index into a hash-based object throws',
            start     => Local::Record->new,
            steps     => [0],
            expected  => [ died => q{dig_m: step 1, '0': Not an ARRAY reference} ],
        },
        {   test_name => 'an index into a string throws',
            start     => 'Local::Record',
            steps     => [0],
            expected  =>
                [ died => q{dig_m: step 1, '0': Can't use string ("Local::Record") as an ARRAY ref while "strict refs" in use}, ],
        },
    );

    plan tests => scalar @cases;

    outcome_is( function => \&dig_m, %$_ ) for @cases;
};

subtest 'dig_m(..., other step, ...)' => sub {
    my $customer = Local::Record->new( data => { zip => '94612' } );

    my @cases = (
        {   test_name => 'each step is a method call',
            start     => Local::Record->new( customer => Local::Record->new( city => 'Oakland' ) ),
            steps     => [qw(customer city)],
            expected  => [ returned => 'Oakland' ],
        },
        {   test_name => 'a class name as the start calls a class method',
            start     => 'Local::Record',
            steps     => ['describe'],
            expected  => [ returned => 'the Local::Record class' ],
        },
        {   test_name => 'an array-based object is called, not indexed',
            start     => Local::Pair->new( 'color', 'blue' ),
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

package Local::Pair;

sub new {
    my ( $class, $key, $value ) = @_;

    my $new_pair = bless [ $key, $value ], $class;

    return $new_pair;
}

sub value {
    my ($self) = @_;

    return $self->[1];
}

package Local::Listish;    ## no critic (Modules::ProhibitMultiplePackages) stand-in classes for this file

use overload
    q{@{}}   => sub { return $_[0]->{values} },
    fallback => 1;

sub new {
    my ( $class, @values ) = @_;

    my $new_listish = bless { values => \@values }, $class;

    return $new_listish;
}
