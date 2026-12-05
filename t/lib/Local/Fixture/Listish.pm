package Local::Fixture::Listish;

# A hash-based class that overloads @{}, so it can be indexed like an array

use strict;
use warnings;

use overload
    q{@{}}   => sub { return $_[0]->{values} },
    fallback => 1;

sub new {
    my ( $class, @values ) = @_;

    my $new_listish = bless { values => \@values }, $class;

    return $new_listish;
}

1;
