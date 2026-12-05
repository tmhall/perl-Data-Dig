package Local::Fixture::Record;

# A hash-based class to dig through: an accessor per field, and methods that
# show context, return lists and strings, and throw

use strict;
use warnings;

{
    my $last_context;

    sub last_context {
        my ($class) = @_;

        return $last_context;
    }

    # Notes the context it was called in, for last_context
    sub note_context {
        my ($self) = @_;

        my $wantarray = wantarray;

        $last_context
            = $wantarray         ? 'list'
            : defined $wantarray ? 'scalar'
            :                      'void';

        return $self;
    }
}

sub new {
    my ( $class, %fields ) = @_;

    my $new_record = bless {%fields}, $class;

    return $new_record;
}

for my $field (qw(customer address city items data name)) {
    no strict 'refs';    ## no critic (ProhibitNoStrict) one accessor per field
    *{$field} = sub { return $_[0]{$field} };
}

sub tags {
    my ($self) = @_;

    return @{ $self->{tags} };
}

sub nothing {
    return;
}

sub class_name {
    return 'Local::Fixture::Record';
}

sub describe {
    my ($class) = @_;

    my $description = "the $class class";

    return $description;
}

sub fail_with_string {
    die "failed in a method\n";
}

sub fail_with_object {
    die Local::Fixture::Record->new( name => 'an exception object' );
}

1;
