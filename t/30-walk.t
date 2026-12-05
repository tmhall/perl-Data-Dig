## no critic (Modules::ProhibitExcessMainComplexity) the subtests are independent; their loops only add up

use strict;
use warnings;

use Test::More tests => 8;

use Carp qw(confess);
use FindBin ();

use Data::Dig qw(dig dig_m);

use lib "$FindBin::Bin/lib";
use Local::Fixture::Autoloaded;
use Local::Fixture::DiggableRecord;
use Local::Fixture::Record;

# What dig and dig_m share: checking the steps, stopping, context and
# exceptions

subtest 'dig[_m](..., undef or reference step, ...) throws' => sub {
    my @functions = (    #
        { function_name => 'dig',   function => \&dig },
        { function_name => 'dig_m', function => \&dig_m },
    );

    my $order = Local::Fixture::Record->new( city => 'Oakland' );

    my @cases = (
        {   test_name          => 'an undef step',
            start              => $order,
            steps              => [ 'no_such_method', undef ],
            expected_exception => 'step 2 is undef',
        },
        {   test_name          => 'an ARRAY reference step',
            start              => $order,
            steps              => [ 'no_such_method', ['city'] ],
            expected_exception => 'step 2 is a reference, not a method name, hash key or array index',
        },
        {   test_name          => 'a HASH reference step',
            start              => $order,
            steps              => [ 'no_such_method', { city => 1 } ],
            expected_exception => 'step 2 is a reference, not a method name, hash key or array index',
        },
        {   test_name          => 'a reference step, even when the start is undef',
            start              => undef,
            steps              => [ 'no_such_method', ['city'] ],
            expected_exception => 'step 2 is a reference, not a method name, hash key or array index',
        },
    );

    plan tests => 2 * @cases * @functions;

    for my $case (@cases) {
        my $test_name          = delete $case->{test_name};
        my $start              = delete $case->{start};
        my $steps              = delete $case->{steps};
        my $expected_exception = delete $case->{expected_exception};

        if ( my @unrecognized_keys = sort keys %$case ) {
            confess "Unrecognized keys: @unrecognized_keys";
        }

        # Each function checks the steps the same way, and names itself in the message
        for my $function_entry (@functions) {
            my $function_name = $function_entry->{function_name};
            my $function      = $function_entry->{function};

            my $lived = eval {
                $function->( $start, @$steps );
                1;
            };
            my $error = $@;

            ok( !$lived, "$function_name: $test_name: dies" );

            # croak reports the line that called the function, in this file; older Carp ends without a period
            like(
                $error,
                qr/\A \Q$function_name: $expected_exception\E [ ] at [ ] \Q${\__FILE__}\E [ ] line [ ] \d+ \.? \n \z/x,
                "$function_name: $test_name: says why"
            );
        }
    }
};

subtest 'dig[_m](false or lone start, ...) returns' => sub {
    my @functions = (    #
        { function_name => 'dig',   function => \&dig },
        { function_name => 'dig_m', function => \&dig_m },
    );

    my $order = Local::Fixture::Record->new( city => 'Oakland' );

    my @cases = (
        {   test_name         => 'an undef start returns nothing',
            start             => undef,
            steps             => ['city'],
            expected_returned => [],
        },
        {   test_name         => 'a start of 0 returns nothing',
            start             => 0,
            steps             => ['city'],
            expected_returned => [],
        },
        {   test_name         => q{a start of '' returns nothing},
            start             => '',
            steps             => ['city'],
            expected_returned => [],
        },
        {   test_name         => 'no steps returns the start',
            start             => $order,
            steps             => [],
            expected_returned => [$order],
        },
        {   test_name         => 'no steps and a false start returns nothing',
            start             => 0,
            steps             => [],
            expected_returned => [],
        },
    );

    plan tests => @cases * @functions;

    for my $case (@cases) {
        my $test_name         = delete $case->{test_name};
        my $start             = delete $case->{start};
        my $steps             = delete $case->{steps};
        my $expected_returned = delete $case->{expected_returned};

        if ( my @unrecognized_keys = sort keys %$case ) {
            confess "Unrecognized keys: @unrecognized_keys";
        }

        for my $function_entry (@functions) {
            my $function_name = $function_entry->{function_name};
            my $function      = $function_entry->{function};

            my @returned = $function->( $start, @$steps );

            is_deeply( \@returned, $expected_returned, "$function_name: $test_name" );
        }
    }
};

subtest 'dig[_m](..., false value part-way, ...) returns' => sub {
    my @functions = (    #
        { function_name => 'dig',   function => \&dig },
        { function_name => 'dig_m', function => \&dig_m },
    );

    my $order = Local::Fixture::Record->new( city => 0, name => undef );

    my @cases = (
        {   test_name         => 'undef part-way returns nothing',
            start             => $order,
            steps             => [qw(name length)],
            expected_returned => [],
        },
        {   test_name         => 'a false last step is returned',
            start             => $order,
            steps             => ['city'],
            expected_returned => [0],
        },
        {   test_name         => 'an undef last step is returned',
            start             => $order,
            steps             => ['name'],
            expected_returned => [undef],
        },
    );

    plan tests => @cases * @functions;

    for my $case (@cases) {
        my $test_name         = delete $case->{test_name};
        my $start             = delete $case->{start};
        my $steps             = delete $case->{steps};
        my $expected_returned = delete $case->{expected_returned};

        if ( my @unrecognized_keys = sort keys %$case ) {
            confess "Unrecognized keys: @unrecognized_keys";
        }

        for my $function_entry (@functions) {
            my $function_name = $function_entry->{function_name};
            my $function      = $function_entry->{function};

            my @returned = $function->( $start, @$steps );

            is_deeply( \@returned, $expected_returned, "$function_name: $test_name" );
        }
    }
};

subtest 'dig[_m](..., false value part-way, ...) throws' => sub {
    my @functions = (    #
        { function_name => 'dig',   function => \&dig },
        { function_name => 'dig_m', function => \&dig_m },
    );

    my $order = Local::Fixture::Record->new( customer => '' );

    my @cases = (
        {   test_name          => q{'' part-way, as the chain by hand would},
            start              => $order,
            steps              => [qw(customer address)],
            expected_exception => q{step 2, 'address': Can't call method "address" without a package or object reference},
        },
    );

    plan tests => 2 * @cases * @functions;

    for my $case (@cases) {
        my $test_name          = delete $case->{test_name};
        my $start              = delete $case->{start};
        my $steps              = delete $case->{steps};
        my $expected_exception = delete $case->{expected_exception};

        if ( my @unrecognized_keys = sort keys %$case ) {
            confess "Unrecognized keys: @unrecognized_keys";
        }

        for my $function_entry (@functions) {
            my $function_name = $function_entry->{function_name};
            my $function      = $function_entry->{function};

            my $lived = eval {
                $function->( $start, @$steps );
                1;
            };
            my $error = $@;

            ok( !$lived, "$function_name: $test_name: dies" );

            # croak reports the line that called the function, in this file; older Carp ends without a period
            like(
                $error,
                qr/\A \Q$function_name: $expected_exception\E [ ] at [ ] \Q${\__FILE__}\E [ ] line [ ] \d+ \.? \n \z/x,
                "$function_name: $test_name: says why"
            );
        }
    }
};

subtest 'dig[_m](..., 0 part-way, ...) throws' => sub {
    my @functions = (    #
        { function_name => 'dig',   function => \&dig },
        { function_name => 'dig_m', function => \&dig_m },
    );

    plan tests => 2 * @functions;

    my $order = Local::Fixture::Record->new( city => 0 );

    for my $function_entry (@functions) {
        my $function_name = $function_entry->{function_name};
        my $function      = $function_entry->{function};

        my $lived = eval {
            $function->( $order, qw(city address) );
            1;
        };
        my $error = $@;

        ok( !$lived, "$function_name: 0 part-way dies, as the chain by hand would" );

        # Perl's message for 0->method differs between versions, so only its start is checked
        like(
            $error,
            qr/\A \Q$function_name\E: [ ] step [ ] 2, [ ] 'address': [ ] Can't [ ] /x,
            "$function_name: 0 part-way says which step"
        );
    }
};

subtest 'dig[_m](...) in each context' => sub {
    plan tests => 11;

    my $order
        = Local::Fixture::Record->new( tags => [qw(new paid)], customer => Local::Fixture::Record->new( city => 'Oakland' ) );

    my @tags = dig( $order, 'tags' );
    is_deeply( \@tags, [qw(new paid)], 'dig: a last step that returns a list, in list context' );

    my $tag_count = dig_m( $order, 'tags' );
    is( $tag_count, 2, 'dig_m: a last step that returns a list, in scalar context' );

    my @nothing = dig( Local::Fixture::Record->new, qw(customer city) );
    is_deeply( \@nothing, [], 'dig: a stop gives an empty list in list context' );

    my $nothing = dig( {}, qw(customer city) );
    is( $nothing, undef, 'dig: a stop gives undef in scalar context' );

    my $nothing_from_undef = dig( undef, 'city' );
    is( $nothing_from_undef, undef, 'dig: an undef start gives undef in scalar context' );

    for my $function_name (qw(dig dig_m)) {
        my $function = $function_name eq 'dig' ? \&dig : \&dig_m;

        # A fresh record for each check, so a step that never ran reads undef
        my $scalar_order = Local::Fixture::Record->new( customer => Local::Fixture::Record->new( city => 'Oakland' ) );
        my @list         = $function->( $scalar_order, qw(note_context customer city) );
        is( $scalar_order->last_context, 'scalar', "$function_name: a step before the last runs in scalar context" );

        my $list_order = Local::Fixture::Record->new;
        @list = $function->( $list_order, 'note_context' );
        is( $list_order->last_context, 'list', "$function_name: the last step runs in list context" );

        my $void_order = Local::Fixture::Record->new;
        $function->( $void_order, 'note_context' );
        is( $void_order->last_context, 'void', "$function_name: the last step runs in void context" );
    }
};

subtest 'dig[_m](...) when a step throws' => sub {
    plan tests => 7;

    my $order = Local::Fixture::Record->new;

    my $string_error = eval { dig( $order, 'fail_with_string' ); 1 } ? 'lived' : $@;
    is( $string_error, "failed in a method\n", q{dig: a method's string exception is rethrown untouched} );

    my $exception = eval { dig_m( $order, 'fail_with_object' ); 1 } ? 'lived' : $@;
    isa_ok( $exception, 'Local::Fixture::Record', q{dig_m: a method's exception object} );
    is( $exception->name, 'an exception object', 'dig_m: the exception object is rethrown untouched' );

    is( dig( Local::Fixture::Autoloaded->new, 'anything' ), 'autoloaded anything', 'dig: a method from AUTOLOAD is called' );

    # Older Carp ends a croak without a period, and, depending on its
    # version, may add the last filehandle read
    my $line                 = __LINE__ + 1;
    my $missing_method_error = eval { dig( $order, q{missing} ); 1 } ? q{lived} : $@;
    my $missing_method = q{dig: step 1, 'missing': Can't locate object method "missing" via package "Local::Fixture::Record"};
    my $at_line        = qr{ [ ] at [ ] \Q${\__FILE__}\E [ ] line [ ] $line }x;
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

    my $order = Local::Fixture::DiggableRecord->new( customer => Local::Fixture::Record->new( city => 'Oakland' ) );

    is( $order->dig(qw(customer city)),   'Oakland', 'dig works as a method once imported into a class' );
    is( $order->dig_m(qw(customer city)), 'Oakland', 'dig_m works as a method once imported into a class' );
};
