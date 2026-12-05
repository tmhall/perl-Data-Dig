package Local::Fixture::OverloadsArrayDeref;

# A hash-based class that overloads array dereference, @{}, so it can be
# indexed like an array

use strict;
use warnings;

use overload
    q{@{}}   => 'array_ref',
    fallback => 1;

sub new {
    my ( $class, @values ) = @_;

    my $new_overloading_object = bless { array_ref => \@values }, $class;

    return $new_overloading_object;
}

sub array_ref {
    my ($self) = @_;

    return $self->{array_ref};
}

1;
