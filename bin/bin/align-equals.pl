#!/usr/bin/env perl
use strict;
use warnings;
use feature 'signatures';

sub usage() {
    print STDERR "Usage: align_equals.pl < selection.txt\n";
    print STDERR "Align assignment-like lines from standard input; write the result to standard output.\n";
}

if (@ARGV) {
    if (@ARGV == 1 && ($ARGV[0] eq '-h' || $ARGV[0] eq '--help')) {
        usage();
        exit 0;
    }
    usage();
    exit 2;
}

my $input = do { local $/; <STDIN> // '' };
my @lines = $input =~ /([^\n]*\n|[^\n]+\z)/g;
my @records;
my $master_indent;
my $group_id = -1;
my $previous_was_assignment = 0;

for my $raw_line (@lines) {
    my $ending = '';
    $raw_line =~ s/(\r?\n)\z/$ending = $1; ''/e;

    my ($indent) = $raw_line =~ /\A([ \t]*)/;
    my $body = substr($raw_line, length($indent));
    my $equal_pos = index($body, '=');
    my $is_assignment = 0;

    if ($equal_pos >= 0) {
        my $before = $equal_pos > 0 ? substr($body, $equal_pos - 1, 1) : '';
        my $after = substr($body, $equal_pos + 1, 1);
        $is_assignment = 1
            if $after =~ /[ \t]/ && $before !~ /[=!<>]/;
    }

    if ($is_assignment) {
        $master_indent //= $indent;
        if (!$previous_was_assignment) {
            $group_id++;
        }
        my $lhs = substr($body, 0, $equal_pos);
        $lhs =~ s/[ \t]+\z//;
        my $rhs = substr($body, $equal_pos + 1);
        push @records, {
            ending => $ending,
            assignment => 1,
            group => $group_id,
            lhs => $lhs,
            rhs => $rhs,
        };
        $previous_was_assignment = 1;
    } else {
        push @records, {
            ending => $ending,
            assignment => 0,
            blank => ($body =~ /\A[ \t]*\z/) ? 1 : 0,
            body => $body,
        };
        $previous_was_assignment = 0;
    }
}

# With no recognized assignment there is no master indentation to apply.
if (!defined $master_indent) {
    print $input;
    exit 0;
}

my %group_max_lhs;
for my $record (@records) {
    next unless $record->{assignment};
    my $length = length($record->{lhs});
    $group_max_lhs{$record->{group}} = $length
        if !defined($group_max_lhs{$record->{group}})
        || $length > $group_max_lhs{$record->{group}};
}

for my $record (@records) {
    if ($record->{assignment}) {
        my $padding = $group_max_lhs{$record->{group}} - length($record->{lhs}) + 1;
        print $master_indent, $record->{lhs}, (' ' x $padding), '=',
            $record->{rhs}, $record->{ending};
    } elsif ($record->{blank}) {
        print $record->{ending};
    } else {
        my $body = $record->{body};
        $body =~ s/\A[ \t]+//;
        print $master_indent, $body, $record->{ending};
    }
}
