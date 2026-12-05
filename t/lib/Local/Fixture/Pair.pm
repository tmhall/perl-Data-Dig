package Local::Fixture::Pair;

# An array-based class: a key and a value, with a method for the value

use strict;
use warnings;

sub new {
    my ( $class, $key, $value ) = @_;

    my $new_pair = bless [ $key, $value ], $class;

    return $new_pair;
}

sub value {
    my ($self) = @_;

    return $self->[1];
}

1;
