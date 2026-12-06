use strict;
use warnings;

use Test::More tests => 7;

use Carp qw(confess);
use FindBin ();

use Data::Dig qw(dig);

use lib "$FindBin::Bin/lib";
use Local::Fixture::Record;
use Local::TestData;

# What each step does depends on the value in hand at that step

subtest 'dig(object or class name, ...) returns' => sub {
    my $test_data = Local::TestData->new;

    my $address_def = $test_data->define_object(
        name  => 'address',
        class => 'Local::Fixture::Record',
        new   => { city => 'Oakland' },
    );
    my $customer_def = $test_data->define_object(
        name  => 'customer',
        class => 'Local::Fixture::Record',
        new   => { address => $address_def, unblessed_hash => { zip => '94612' } },
    );
    my $order_def = $test_data->define_object(
        name  => 'order',
        class => 'Local::Fixture::Record',
        new   => { customer => $customer_def },
    );

    my @cases = (
        {   why               => 'each step is a method call',
            start_def         => $order_def,
            steps             => [qw(customer address city)],
            expected_returned => ['Oakland'],
        },
        {   why               => 'a class name as the start calls a class method',
            start_def         => 'Local::Fixture::Record',
            steps             => ['describe'],
            expected_returned => ['the Local::Fixture::Record class'],
        },
        {   why               => 'a string returned part-way is a class name for the next step',
            start_def         => $order_def,
            steps             => [qw(class_name describe)],
            expected_returned => ['the Local::Fixture::Record class'],
        },
        {   why               => 'an unblessed hash returned by a method is read by key',
            start_def         => $order_def,
            steps             => [qw(customer unblessed_hash zip)],
            expected_returned => ['94612'],
        },
    );

    plan tests => scalar @cases;

    for my $case (@cases) {
        my $why               = delete $case->{why};
        my $start_def         = delete $case->{start_def};
        my $steps             = delete $case->{steps};
        my $expected_returned = delete $case->{expected_returned};

        if ( my @unrecognized_keys = sort keys %$case ) {
            confess "Unrecognized keys: @unrecognized_keys";
        }

        my $formatted_call              = $test_data->format_call( 'dig', $start_def, @$steps );
        my $formatted_expected_returned = $test_data->format_list(@$expected_returned);
        my $test_name                   = "$formatted_call returns $formatted_expected_returned: $why";

        my $start = $test_data->build($start_def);

        my @returned = dig( $start, @$steps );

        is_deeply( \@returned, $expected_returned, $test_name );
    }
};

subtest 'dig(object or class name, ...) throws' => sub {
    my $test_data = Local::TestData->new;

    my $order_def = $test_data->define_object(
        name  => 'order',
        class => 'Local::Fixture::Record',
        new   => { customer => 'a customer' },
    );

    my @cases = (
        {   why                => 'a blessed hash is never read by key, even a key it holds',
            start_def          => $order_def,
            steps              => ['_customer'],
            expected_exception =>
                q{dig: step 1, '_customer': Can't locate object method "_customer" via package "Local::Fixture::Record"},
        },
    );

    plan tests => 2 * @cases;

    for my $case (@cases) {
        my $why                = delete $case->{why};
        my $start_def          = delete $case->{start_def};
        my $steps              = delete $case->{steps};
        my $expected_exception = delete $case->{expected_exception};

        if ( my @unrecognized_keys = sort keys %$case ) {
            confess "Unrecognized keys: @unrecognized_keys";
        }

        my $formatted_call = $test_data->format_call( 'dig', $start_def, @$steps );

        my $start = $test_data->build($start_def);

        my $lived = eval {
            dig( $start, @$steps );
            1;
        };
        my $error = $@;

        ok( !$lived, "$formatted_call dies: $why" );

        # croak reports the line that called dig, in this file; older Carp ends without a period
        like(
            $error,
            qr/\A \Q$expected_exception\E [ ] at [ ] \Q${\__FILE__}\E [ ] line [ ] \d+ \.? \n \z/x,
            "$formatted_call says: $expected_exception"
        );
    }
};

subtest 'dig(unblessed HASH, ...) returns' => sub {
    my $test_data = Local::TestData->new;

    my @cases = (
        {   why               => 'each step is a key',
            start_def         => { customer => { address => { city => 'Oakland' } } },
            steps             => [qw(customer address city)],
            expected_returned => ['Oakland'],
        },
        {   why               => 'an integer step is a key too',
            start_def         => { 0 => 'zero' },
            steps             => [0],
            expected_returned => ['zero'],
        },
        {   why               => 'a missing key part-way stops the walk',
            start_def         => { customer => {} },
            steps             => [qw(customer address city)],
            expected_returned => [],
        },
        {   why               => 'a key holding undef part-way stops the walk',
            start_def         => { customer => { address => undef } },
            steps             => [qw(customer address city)],
            expected_returned => [],
        },
        {   why               => 'a missing last key gives undef',
            start_def         => { customer => {} },
            steps             => [qw(customer address)],
            expected_returned => [undef],
        },
    );

    plan tests => scalar @cases;

    for my $case (@cases) {
        my $why               = delete $case->{why};
        my $start_def         = delete $case->{start_def};
        my $steps             = delete $case->{steps};
        my $expected_returned = delete $case->{expected_returned};

        if ( my @unrecognized_keys = sort keys %$case ) {
            confess "Unrecognized keys: @unrecognized_keys";
        }

        my $formatted_call              = $test_data->format_call( 'dig', $start_def, @$steps );
        my $formatted_expected_returned = $test_data->format_list(@$expected_returned);
        my $test_name                   = "$formatted_call returns $formatted_expected_returned: $why";

        my $start = $test_data->build($start_def);

        my @returned = dig( $start, @$steps );

        is_deeply( \@returned, $expected_returned, $test_name );
    }
};

subtest 'dig(unblessed HASH, ...) never autovivifies' => sub {
    plan tests => 1;

    my $test_data = Local::TestData->new;

    my $order_def = $test_data->define_data(
        name  => 'order',
        value => { customer => {} },
    );
    my @steps          = qw(customer address city);
    my $expected_order = { customer => {} };

    my $formatted_call  = $test_data->format_call( 'dig', $order_def, @steps );
    my $formatted_order = $test_data->format_value($expected_order);
    my $test_name = "$formatted_call leaves \$order as $formatted_order: walking through a missing key never autovivifies it";

    my $order = $test_data->build($order_def);
    dig( $order, @steps );

    is_deeply( $order, $expected_order, $test_name );
};

subtest 'dig(unblessed ARRAY, ...) returns' => sub {
    my $test_data = Local::TestData->new;

    my $items_def = $test_data->define_data(
        name  => 'items',
        value => [ { name => 'first' }, { name => 'second' } ],
    );

    my @cases = (
        {   why               => 'an integer step is an index',
            start_def         => $items_def,
            steps             => [qw(1 name)],
            expected_returned => ['second'],
        },
        {   why               => 'a negative index counts from the end',
            start_def         => $items_def,
            steps             => [qw(-2 name)],
            expected_returned => ['first'],
        },
        {   why               => 'an index past the end part-way stops the walk',
            start_def         => $items_def,
            steps             => [qw(5 name)],
            expected_returned => [],
        },
        {   why               => 'an index past the end as the last step gives undef',
            start_def         => $items_def,
            steps             => [5],
            expected_returned => [undef],
        },
    );

    plan tests => scalar @cases;

    for my $case (@cases) {
        my $why               = delete $case->{why};
        my $start_def         = delete $case->{start_def};
        my $steps             = delete $case->{steps};
        my $expected_returned = delete $case->{expected_returned};

        if ( my @unrecognized_keys = sort keys %$case ) {
            confess "Unrecognized keys: @unrecognized_keys";
        }

        my $formatted_call              = $test_data->format_call( 'dig', $start_def, @$steps );
        my $formatted_expected_returned = $test_data->format_list(@$expected_returned);
        my $test_name                   = "$formatted_call returns $formatted_expected_returned: $why";

        my $start = $test_data->build($start_def);

        my @returned = dig( $start, @$steps );

        is_deeply( \@returned, $expected_returned, $test_name );
    }
};

subtest 'dig(unblessed ARRAY, ...) throws' => sub {
    my $test_data = Local::TestData->new;

    my @cases = (
        {   why                => 'a step that is not an integer',
            start_def          => [],
            steps              => ['name'],
            expected_exception => q{dig: step 1, 'name': not an array index, and the value is an unblessed ARRAY reference},
        },
        {   why                => 'a number that is not an integer',
            start_def          => [],
            steps              => ['1.5'],
            expected_exception => q{dig: step 1, '1.5': not an array index, and the value is an unblessed ARRAY reference},
        },
    );

    plan tests => 2 * @cases;

    for my $case (@cases) {
        my $why                = delete $case->{why};
        my $start_def          = delete $case->{start_def};
        my $steps              = delete $case->{steps};
        my $expected_exception = delete $case->{expected_exception};

        if ( my @unrecognized_keys = sort keys %$case ) {
            confess "Unrecognized keys: @unrecognized_keys";
        }

        my $formatted_call = $test_data->format_call( 'dig', $start_def, @$steps );

        my $start = $test_data->build($start_def);

        my $lived = eval {
            dig( $start, @$steps );
            1;
        };
        my $error = $@;

        ok( !$lived, "$formatted_call dies: $why" );

        # croak reports the line that called dig, in this file; older Carp ends without a period
        like(
            $error,
            qr/\A \Q$expected_exception\E [ ] at [ ] \Q${\__FILE__}\E [ ] line [ ] \d+ \.? \n \z/x,
            "$formatted_call says: $expected_exception"
        );
    }
};

subtest 'dig(other reference, ...) throws' => sub {
    my $test_data = Local::TestData->new;

    my @cases = (
        {   why                => 'a CODE reference',
            start_def          => { code_ref => sub {'ran'} },
            steps              => [qw(code_ref name)],
            expected_exception => q{dig: step 2, 'name': can't dig into an unblessed CODE reference},
        },
        {   why                => 'a SCALAR reference',
            start_def          => \'text',
            steps              => ['name'],
            expected_exception => q{dig: step 1, 'name': can't dig into an unblessed SCALAR reference},
        },
    );

    plan tests => 2 * @cases;

    for my $case (@cases) {
        my $why                = delete $case->{why};
        my $start_def          = delete $case->{start_def};
        my $steps              = delete $case->{steps};
        my $expected_exception = delete $case->{expected_exception};

        if ( my @unrecognized_keys = sort keys %$case ) {
            confess "Unrecognized keys: @unrecognized_keys";
        }

        my $formatted_call = $test_data->format_call( 'dig', $start_def, @$steps );

        my $start = $test_data->build($start_def);

        my $lived = eval {
            dig( $start, @$steps );
            1;
        };
        my $error = $@;

        ok( !$lived, "$formatted_call dies: $why" );

        # croak reports the line that called dig, in this file; older Carp ends without a period
        like(
            $error,
            qr/\A \Q$expected_exception\E [ ] at [ ] \Q${\__FILE__}\E [ ] line [ ] \d+ \.? \n \z/x,
            "$formatted_call says: $expected_exception"
        );
    }
};
