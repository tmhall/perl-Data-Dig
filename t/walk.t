use strict;
use warnings;

use Test::More tests => 6;

use FindBin ();

use Data::Dig qw(dig dig_m);

use lib "$FindBin::Bin/lib";
use Local::Outcome qw(outcome_is outcome_of);
use Local::Record;

# What dig and dig_m share: checking the steps, stopping, context and
# exceptions

subtest 'dig(..., undef or reference step, ...)' => sub {
    my $order = Local::Record->new( city => 'Oakland' );

    my @cases = (
        {   test_name => 'dig: an undef step croaks',
            function  => \&dig,
            start     => $order,
            steps     => [ 'customer', undef ],
            expected  => [ died => 'dig: step 2 is undef' ],
        },
        {   test_name => 'dig_m: an undef step croaks',
            function  => \&dig_m,
            start     => $order,
            steps     => [undef],
            expected  => [ died => 'dig_m: step 1 is undef' ],
        },
        {   test_name => 'dig: a reference step croaks',
            function  => \&dig,
            start     => $order,
            steps     => [ ['city'] ],
            expected  => [ died => 'dig: step 1 is a reference, not a method name, hash key or array index' ],
        },
        {   test_name => 'dig_m: a reference step croaks',
            function  => \&dig_m,
            start     => $order,
            steps     => [ 'city', {} ],
            expected  => [ died => 'dig_m: step 2 is a reference, not a method name, hash key or array index' ],
        },
        {   test_name => 'dig: a reference step croaks even when the start is undef',
            function  => \&dig,
            start     => undef,
            steps     => [ ['city'] ],
            expected  => [ died => 'dig: step 1 is a reference, not a method name, hash key or array index' ],
        },
    );

    plan tests => scalar @cases;

    outcome_is(%$_) for @cases;
};

subtest 'dig(false or lone start, ...)' => sub {
    my $order = Local::Record->new( city => 'Oakland' );

    my @cases = (
        {   test_name => 'dig: an undef start returns nothing',
            function  => \&dig,
            start     => undef,
            steps     => ['city'],
            expected  => ['returned'],
        },
        {   test_name => 'dig: a start of 0 returns nothing',
            function  => \&dig,
            start     => 0,
            steps     => ['city'],
            expected  => ['returned'],
        },
        {   test_name => q{dig_m: a start of '' returns nothing},
            function  => \&dig_m,
            start     => '',
            steps     => ['city'],
            expected  => ['returned'],
        },
        {   test_name => 'dig: no steps returns the start',
            function  => \&dig,
            start     => $order,
            steps     => [],
            expected  => [ returned => $order ],
        },
        {   test_name => 'dig_m: no steps and a false start returns nothing',
            function  => \&dig_m,
            start     => 0,
            steps     => [],
            expected  => ['returned'],
        },
    );

    plan tests => 1 + @cases;

    outcome_is(%$_) for @cases;

    is( scalar dig( undef, 'city' ), undef, 'dig: an undef start returns undef in scalar context' );
};

subtest 'dig(..., false value part-way, ...)' => sub {
    my $order = Local::Record->new( customer => '', city => 0, name => undef );

    my @cases = (
        {   test_name => q{dig: '' part-way throws, as the chain by hand would},
            function  => \&dig,
            start     => $order,
            steps     => [qw(customer address)],
            expected  => [ died => q{dig: step 2, 'address': Can't call method "address" without a package or object reference} ],
        },
        {   test_name => q{dig_m: '' part-way throws, as the chain by hand would},
            function  => \&dig_m,
            start     => $order,
            steps     => [qw(customer address)],
            expected  =>
                [ died => q{dig_m: step 2, 'address': Can't call method "address" without a package or object reference} ],
        },
        {   test_name => 'dig: undef part-way returns nothing',
            function  => \&dig,
            start     => $order,
            steps     => [qw(name length)],
            expected  => ['returned'],
        },
        {   test_name => 'dig: a false last step is returned',
            function  => \&dig,
            start     => $order,
            steps     => ['city'],
            expected  => [ returned => 0 ],
        },
        {   test_name => 'dig_m: an undef last step is returned',
            function  => \&dig_m,
            start     => $order,
            steps     => ['name'],
            expected  => [ returned => undef ],
        },
    );

    plan tests => 1 + @cases;

    outcome_is(%$_) for @cases;

    # Perl's message for 0->method differs between versions
    my $outcome = outcome_of( sub { dig( $order, qw(city address) ) } );
    like(
        $outcome->[1],
        qr/\A dig: [ ] step [ ] 2, [ ] 'address': [ ] Can't [ ] /x,
        'dig: 0 part-way throws, as the chain by hand would'
    );
};

subtest 'dig(...) in each context' => sub {
    plan tests => 10;

    my $order = Local::Record->new( tags => [qw(new paid)], customer => Local::Record->new( city => 'Oakland' ) );

    my @tags = dig( $order, 'tags' );
    is_deeply( \@tags, [qw(new paid)], 'dig: a last step that returns a list, in list context' );

    my $tag_count = dig_m( $order, 'tags' );
    is( $tag_count, 2, 'dig_m: a last step that returns a list, in scalar context' );

    my @nothing = dig( Local::Record->new, qw(customer city) );
    is_deeply( \@nothing, [], 'dig: a stop gives an empty list in list context' );

    my $nothing = dig( {}, qw(customer city) );
    is( $nothing, undef, 'dig: a stop gives undef in scalar context' );

    for my $function_name (qw(dig dig_m)) {
        my $function = $function_name eq 'dig' ? \&dig : \&dig_m;

        my @list = $function->( $order, qw(note_context customer city) );
        is( Local::Record->last_context, 'scalar', "$function_name: a step before the last runs in scalar context" );

        @list = $function->( $order, 'note_context' );
        is( Local::Record->last_context, 'list', "$function_name: the last step runs in list context" );

        $function->( $order, 'note_context' );
        is( Local::Record->last_context, 'void', "$function_name: the last step runs in void context" );
    }
};

subtest 'dig(...) when a step throws' => sub {
    plan tests => 7;

    my $order = Local::Record->new;

    is_deeply(
        outcome_of( sub { dig( $order, 'fail_with_string' ) } ),
        [ died => "failed in a method\n" ],
        q{dig: a method's string exception is rethrown untouched},
    );

    my $exception = outcome_of( sub { dig_m( $order, 'fail_with_object' ) } )->[1];
    isa_ok( $exception, 'Local::Record', q{dig_m: a method's exception object} );
    is( $exception->name, 'an exception object', 'dig_m: the exception object is rethrown untouched' );

    is( dig( Local::Autoloaded->new, 'anything' ), 'autoloaded anything', 'dig: a method from AUTOLOAD is called' );

    # Older Carp ends a croak without a period, and, depending on its
    # version, may add the last filehandle read
    my $line                 = __LINE__ + 1;
    my $missing_method_error = eval { dig( $order, q{missing} ); 1 } ? q{lived} : $@;
    my $missing_method       = q{dig: step 1, 'missing': Can't locate object method "missing" via package "Local::Record"};
    my $at_line              = qr{ [ ] at [ ] \Q${\__FILE__}\E [ ] line [ ] $line }x;
    like(
        $missing_method_error,
        qr{ \A \Q$missing_method\E $at_line \.? \n \z }x,
        q{dig: Perl's own error is croaked from the caller's line}
    );

    # Perl adds the last filehandle read to its own message, which is removed
    open my $fh, '<', \"one line\n" or die "Can't open an in-memory file: $!";
    my $read_line = <$fh>;
    $line = __LINE__ + 1;
    my $error = eval { dig_m( [], q{name} ); 1 } ? q{lived} : $@;
    close $fh or die "Can't close an in-memory file: $!";

    my $unblessed = q{dig_m: step 1, 'name': Can't call method "name" on unblessed reference};
    $at_line = qr{ [ ] at [ ] \Q${\__FILE__}\E [ ] line [ ] $line }x;
    my $last_read = qr{ , [ ] <\$fh> [ ] line [ ] 1 }x;
    like(
        $error,
        qr{ \A \Q$unblessed\E $at_line $last_read? \.? \n \z }x,
        q{dig_m: Perl's own error is croaked from the caller's line after a read from a filehandle}
    );

    is( dig( $order, 'nothing' ), undef, 'dig: a method that returns nothing gives undef in scalar context' );
};

subtest '$object->dig(...)' => sub {
    plan tests => 2;

    my $order = Local::DiggableRecord->new( customer => Local::Record->new( city => 'Oakland' ) );

    is( $order->dig(qw(customer city)),   'Oakland', 'dig works as a method once imported into a class' );
    is( $order->dig_m(qw(customer city)), 'Oakland', 'dig_m works as a method once imported into a class' );
};

package Local::Autoloaded;

our $AUTOLOAD;

sub new {
    my ($class) = @_;

    my $new_autoloaded = bless {}, $class;

    return $new_autoloaded;
}

sub AUTOLOAD {    ## no critic (ProhibitAutoloading) what the test is about
    my $method = $AUTOLOAD;
    $method =~ s/.*:://;

    return if $method eq 'DESTROY';

    return "autoloaded $method";
}

package Local::DiggableRecord;    ## no critic (Modules::ProhibitMultiplePackages) stand-in classes for this file

use Data::Dig qw(dig dig_m);

BEGIN {
    our @ISA = (q{Local::Record});    ## no critic (ProhibitExplicitISA) parent is not core in Perl 5.8
}
