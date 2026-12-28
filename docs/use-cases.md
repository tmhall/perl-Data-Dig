# Use cases for `dig` and `dig_m`

What the functions are for, with an example of each use and what to watch for. This is for people working on Data::Dig, and is kept out of the CPAN distribution. The module's POD is the authority on what the functions do, and [edge-cases.md](edge-cases.md) lists the unusual cases.

Most of these come from real code that used an earlier version of the idea ([#1](https://github.com/tmhall/perl-Data-Dig/issues/1)). The examples use a made-up domain of orders, customers and addresses. They use `dig`, and work the same with `dig_m` unless a section says otherwise.

| Use case | Watch for |
|---|---|
| [Look up a value](#look-up-a-value) | |
| [Start from something that may be missing](#start-from-something-that-may-be-missing) | A method call on `undef` still dies |
| [Test whether a value is there, and true](#test-whether-a-value-is-there-and-true) | A `0` or `''` part-way dies |
| [Give a default](#give-a-default) | `//` or `\|\|` |
| [Build a hash of fields](#build-a-hash-of-fields) | Needs `scalar` or a default |
| [Fall back from a foreign key column](#fall-back-from-a-foreign-key-column) | |
| [Go from objects into plain data](#go-from-objects-into-plain-data) | `dig` only |
| [Pick an element of an array](#pick-an-element-of-an-array) | |
| [End on a method that does some work](#end-on-a-method-that-does-some-work) | The last step's context |
| [Take the steps from data](#take-the-steps-from-data) | Untrusted steps |
| [Start from a class](#start-from-a-class) | |
| [Walk objects only](#walk-objects-only) | `dig_m` only |

## Look up a value

The plain case: a few steps, any of which may be missing.

```perl
my $amount = dig( $order, qw(latest_payment amount) );
```

It replaces the guarded chain, which calls `latest_payment` twice:

```perl
my $amount = $order && $order->latest_payment && $order->latest_payment->amount;
```

## Start from something that may be missing

An `undef` start is a stop like any other, so the caller doesn't check it first.

```perl
my $city = dig( $order, qw(customer address city) );
```

**Watch for:** a class can import `dig` as a method, but `$order->dig(...)` dies when `$order` is `undef`, before `dig` runs. The function form is the one that takes in the check.

## Test whether a value is there, and true

```perl
if ( my $address = dig( $order, qw(customer billing_address) ) ) {
    ship_to($address);
}

my @with_email = grep { dig( $_, qw(contact email) ) } @customers;
```

**Watch for:** a missing link and a false last value both test false, but a `0` or `''` before the last step isn't a stop, and the next step on it dies.

## Give a default

```perl
my $items = dig( $order, qw(latest_shipment items) ) // [];
```

**Watch for:** `//` keeps a last value of `0` or `''`, and `||` replaces it. `//` needs Perl 5.10, though Data::Dig doesn't.

## Build a hash of fields

One entry per field, to serialize an object for an API or a report.

```perl
my %row = (
    first_name => scalar dig( $user, qw(person first_name) ),
    email      => scalar dig( $user, qw(person email address) ),
);
```

To leave out a field that has no value, use an empty list as the default:

```perl
my %row = (
    first_name => scalar dig( $user, qw(person first_name) ),
    ( map { ( email => $_ ) } dig( $user, qw(person email address) ) // () ),
);
```

**Watch for:** without `scalar` or a default, a stop gives an empty list, and every pair after it shifts. A closure in a table of fields, `email => sub { dig(...) }`, has the same trap when it is called in list context.

## Fall back from a foreign key column

The column may not be set yet, as on an object that hasn't been saved, so the caller asks the related object.

```perl
my $customer_id = $order->customer_id // dig( $order, qw(customer id) );
```

## Go from objects into plain data

A method may return a decoded JSON hash, and `dig` carries on into it by key.

```perl
my $color = dig( $order, qw(items 0 options color) );
```

**Watch for:** `dig_m` dies here, since it never reads a key.

## Pick an element of an array

```perl
my $rate = dig( $order, 'tax_lines', -1, 'rate' );
```

**Watch for:** an index past either end finds nothing, as a missing key does.

## End on a method that does some work

A step is any method that needs no arguments, not only an accessor.

```perl
if ( dig( $subscription, qw(current_period is_trial) ) ) {
    show_trial_banner();
}

my @bills = dig( $account, qw(billing due_bills) );
```

**Watch for:** the last step runs in the caller's context, so `due_bills` may return a list here and something else, such as a count, in scalar context.

## Take the steps from data

The steps are an ordinary list, so they can come from a variable or a configuration file.

```perl
for my $path ( [qw(shipping address)], [qw(customer address)] ) {
    my $address = dig( $order, @$path );

    next if !$address;

    ship_to($address);
    last;
}
```

**Watch for:** a step on an object can call any of its methods, so don't take steps from a user unchecked.

## Start from a class

The start may be a class name, and the first step a class method.

```perl
my $currency = dig( 'My::Merchant', qw(current default_currency) );
```

## Walk objects only

Among objects such as ORM rows, a plain hash is a mistake. `dig_m` dies on one rather than reading a key.

```perl
my $city = dig_m( $order, qw(customer addresses 0 city) );
```

## Not what they are for

| Need | Instead | Decided in |
|---|---|---|
| A method that needs arguments | Split the walk: `dig` up to the object, call the method, then `dig` again | [#9](https://github.com/tmhall/perl-Data-Dig/issues/9) |
| Running code as a step | The same | [#9](https://github.com/tmhall/perl-Data-Dig/issues/9) |
| Assigning by a path, creating what is missing | Data::Diver's `DiveVal` or `DiveRef` | [#84](https://github.com/tmhall/perl-Data-Dig/issues/84) |
| Treating a missing method as a missing value | Nothing: a missing method is a bug, and dies | [#1](https://github.com/tmhall/perl-Data-Dig/issues/1) |
