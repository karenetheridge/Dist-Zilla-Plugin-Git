use strict;
use warnings;

use Git::Wrapper;
use Path::Tiny qw(path);
use Test::More 0.88;            # done_testing

use lib 't/lib';
use Util;

skip_unless_git_version('2.4.1'); # for push.followTags

plan tests => 4;

init_test(corpus => 'push-format');

$git->add( qw{ dist.ini Changes } );
$git->commit( { message => 'initial commit' } );

# create a clone, and use it to set up origin
my $clone = $base_dir->child('clone');
$git->clone( { quiet=>1, 'no-checkout'=>1, bare=>1 }, "$git_dir", "$clone" );
$git->remote('add', 'origin', "$clone");
$git->config('branch.master.remote', 'origin');
$git->config('branch.master.merge', 'refs/heads/master');

# do the release
append_to_file('Changes',  "\n");
append_to_file('dist.ini', "\n");

new_zilla_from_repo;
$zilla->release;

# Check log
zilla_log_is('Git::Push', <<'');
[Git::Push] pushing to origin HEAD:release/1.23

# check if everything was pushed
my $git = Git::Wrapper->new( "$clone" );
my $cName = $clone->basename;
my ($log) = $git->log( 'release/1.23' );
like( $log->message, qr/v1.23\n[^a-z]*foo[^a-z]*bar[^a-z]*baz/,
      "commit pushed to $cName" );

# check if tag has been correctly created
my @tags = $git->tag;
is( scalar(@tags), 1, "one tag pushed to $cName" );
is( $tags[0], 'v1.23', "found v1.23 tag in $cName" );

done_testing;
