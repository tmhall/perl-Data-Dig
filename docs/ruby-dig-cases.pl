#!/usr/bin/env perl
#
# Data::Dig on the cases in ruby-dig-comparison.md, one line per case: what it
# returns, or the error it throws, without the file and line. Uses lib/ from
# this checkout.
#
#   perl docs/ruby-dig-cases.pl

use strict;
use warnings;

use Config qw(%Config);
use FindBin qw($Bin);
use lib "$Bin/../lib";

use Data::Dig qw(dig dig_m);

## no critic (ProhibitMultiplePackages) the stand-in classes are the cases' data

package WithDig;

sub new {
    my ($class) = @_;

    my $new_with_dig = bless {}, $class;

    return $new_with_dig;
}

sub dig {
    my ( $self, @steps ) = @_;

    return [ 'dug', @steps ];
}

package Autoloaded;

our $AUTOLOAD;

sub new {
    my ($class) = @_;

    my $new_autoloaded = bless {}, $class;

    return $new_autoloaded;
}

sub AUTOLOAD {    ## no critic (ProhibitAutoloading) what the class is for
    my $method = $AUTOLOAD;
    $method =~ s/.*:://;

    return if $method eq 'DESTROY';

    return "autoloaded $method";
}

package ArrayRecord;

sub new {
    my ($class) = @_;

    my $new_array_record = bless [qw(zero one)], $class;

    return $new_array_record;
}

sub name { return 'rec' }

package TiedDefault;

use Tie::Hash ();    # Tie::StdHash
use parent -norequire, 'Tie::StdHash';

sub FETCH {
    my ( $self, $key ) = @_;

    my $value_or_default = exists $self->{$key} ? $self->{$key} : 'default';

    return $value_or_default;
}

package main;

tie my %tied_with_default, 'TiedDefault';    ## no critic (ProhibitTies) the case is a tied hash

my @cases = (
    # 1 Stopping
    [ 'dig({a=>undef}, qw(a b))'   => sub { dig( { a => undef }, qw(a b) ) } ],
    [ 'dig({a=>0}, qw(a b))'       => sub { dig( { a => 0 },     qw(a b) ) } ],
    [ q{dig({a=>''}, qw(a b))}     => sub { dig( { a => q{} },   qw(a b) ) } ],
    [ 'dig({a=>0}, "a")'           => sub { dig( { a => 0 },     'a' ) } ],
    [ 'dig(0, "b")  (false start)' => sub { dig( 0,              'b' ) } ],
    [ 'dig(undef, "b")'            => sub { dig( undef,          'b' ) } ],
    [ 'dig({a=>[0]}, qw(a 0))'     => sub { dig( { a => [0] },   qw(a 0) ) } ],

    # 2 Values that can't be dug
    [ 'dig({a=>1}, qw(a b))' => sub { dig( { a => 1 }, qw(a b) ) } ],
    [   'dig({a=>sub{}}, qw(a b))' => sub {
            dig( { a => sub { } }, qw(a b) );
        }
    ],
    [ 'dig({a=>\1}, qw(a b))' => sub { dig( { a => \1 }, qw(a b) ) } ],

    # 3 Missing keys and defaults
    [ 'dig({}, qw(x y))  (missing key)'    => sub { dig( {},                  qw(x y) ) } ],
    [ 'dig(tied hash with a default, "x")' => sub { dig( \%tied_with_default, 'x' ) } ],

    # 4 Methods
    [ 'dig({a=>WithDig}, qw(a b c))'  => sub { dig( { a => WithDig->new },    qw(a b c) ) } ],
    [ 'dig({a=>Autoloaded}, qw(a b))' => sub { dig( { a => Autoloaded->new }, qw(a b) ) } ],
    [ 'dig({a=>"str"}, qw(a length))' => sub { dig( { a => 'str' },           qw(a length) ) } ],

    # 5 Arrays
    [ 'dig([1,2,3], -1)'      => sub { dig( [ 1, 2, 3 ], -1 ) } ],
    [ 'dig([1,2,3], -4)'      => sub { dig( [ 1, 2, 3 ], -4 ) } ],
    [ 'dig([1,2,3], 5)'       => sub { dig( [ 1, 2, 3 ],  5 ) } ],
    [ 'dig([1,2,3], "1")'     => sub { dig( [ 1, 2, 3 ], '1' ) } ],
    [ 'dig([1,2,3], "01")'    => sub { dig( [ 1, 2, 3 ], '01' ) } ],
    [ 'dig([1,2,3], 1.9)'     => sub { dig( [ 1, 2, 3 ], 1.9 ) } ],
    [ 'dig([1,2,3], "first")' => sub { dig( [ 1, 2, 3 ], 'first' ) } ],
    [ 'dig([1,2,3], 2**70)'   => sub { dig( [ 1, 2, 3 ], 2**70 ) } ],

    # 6 Array-based objects, Perl's nearest to a Struct
    [ 'dig(ArrayRecord, 1)'        => sub { dig( ArrayRecord->new, 1 ) } ],
    [ 'dig_m(ArrayRecord, 1)'      => sub { dig_m( ArrayRecord->new,  1 ) } ],
    [ 'dig_m(ArrayRecord, -1)'     => sub { dig_m( ArrayRecord->new, -1 ) } ],
    [ 'dig_m(ArrayRecord, 9)'      => sub { dig_m( ArrayRecord->new,  9 ) } ],
    [ 'dig_m(ArrayRecord, "name")' => sub { dig_m( ArrayRecord->new, 'name' ) } ],
    [ 'dig_m(ArrayRecord, "nope")' => sub { dig_m( ArrayRecord->new, 'nope' ) } ],
    [ 'dig_m({a=>1}, "a")'         => sub { dig_m( { a => 1 },       'a' ) } ],

    # 7 No steps
    [ 'dig({a=>1})  (no steps)' => sub { dig( { a => 1 } ) } ],
    [ 'dig(undef)  (no steps)'  => sub { dig(undef) } ],

    # 8 Return value and context
    [ 'scalar dig({}, "x")'                  => sub { scalar dig( {}, 'x' ) } ],
    [ 'dig({a=>[1,2]}, "a")  (list context)' => sub { dig( { a => [ 1, 2 ] }, 'a' ) } ],

    # 9 Steps checked before walking
    [ 'dig([undef], 0, undef)  (bad step after a stop)' => sub { dig( [undef], 0, undef ) } ],
    [ 'dig(undef, [])' => sub { dig( undef, [] ) } ],
);

print "perl $Config{version}\n";

for my $case (@cases) {
    my ( $label, $code ) = @{$case};

    printf "%-48s %s\n", $label, outcome_of($code);
}

# The values returned, or the error without its file and line
sub outcome_of {
    my ($code) = @_;

    my @returned;
    my $lived = eval { @returned = $code->(); 1 };

    if ( !$lived ) {
        ( my $error = $@ ) =~ s/ [ ] at [ ] \S+ [ ] line [ ] \d+ \.\n \z //x;

        return "!! $error";
    }

    my $returned_values = @returned ? join q{, }, map { shown($_) } @returned : '()';

    return "=> $returned_values";
}

sub shown {
    my ($value) = @_;

    return 'undef'       if !defined $value;
    return "[@{$value}]" if ref $value eq 'ARRAY';

    my $shown_value = ref $value ? ref $value : "'$value'";

    return $shown_value;
}
