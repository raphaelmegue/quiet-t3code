#!/usr/bin/env bash
# Run before every push: refuses if a commit or a tag not on GitHub yet holds something private.
# It looks for your home folder, full name, email and webhook URLs, and for the words
# listed in private.txt, whole words, one per line (Git ignores that file).
set -euo pipefail
cd "$(dirname "$0")"
git fetch --quiet origin main
{
  printf '%s\n' "$HOME" "$(id -F 2>/dev/null || true)" "$(git config --global user.email || true)"
  for f in .webhook .webhook-adapt private.txt; do [[ ! -f "$f" ]] || { cat "$f"; echo; }; done
} | perl -CSDA -Mutf8 -e '
  my @words = grep { length > 2 && !/^#/ } map { s/^\s+|\s+$//gr } <STDIN>;
  open my $log, "-|:utf8", qw(git log -p --text --no-ext-diff --no-color --format=fuller origin/main..HEAD) or die;
  # Whole words: a first name inside a public GitHub handle is fine.
  my $private = join "|", map { quotemeta } @words;
  $private = qr/(?<![\p{L}\p{N}])(?:$private)(?![\p{L}\p{N}])/i;
  my ($file, %found) = "commit message";
  while (<$log>) {
    if (/^commit /) { $file = "commit message" }
    elsif (/^diff --git .* b\/(.*)/) { $file = $1 }
    next if /^[- ]/ && $file ne "commit message";
    $found{$file} = 1 if /$private/;
  }
  close $log or die "git log failed\n";
  open my $tags, "-|:utf8", qw(git for-each-ref refs/tags --no-merged origin/main), "--format=%(taggername) %(taggeremail) %(contents)" or die;
  while (<$tags>) { $found{"tag message"} = 1 if /$private/ }
  close $tags or die "git for-each-ref failed\n";
  exit 0 unless %found;
  print STDERR "Private text, do not push. Found in:\n", map { "  $_\n" } sort keys %found;
  exit 1;
'
echo "Nothing private in what you are about to push."
