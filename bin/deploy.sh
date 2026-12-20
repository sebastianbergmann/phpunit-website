#!/bin/bash
set -euo pipefail

cd -- "$(dirname -- "$0")/.."

GIT_STATUS=$(git status --porcelain)

if [[ -n "$GIT_STATUS" ]]; then
    echo -e "Uncommitted changes detected - bailing out:\n" >&2
    echo -e "$GIT_STATUS\n" >&2
    exit 1
fi

# git status does not report ignored files, but rsync would upload them
IGNORED_FILES=$(git ls-files --others --ignored --exclude-standard -- public/)

if [[ -n "$IGNORED_FILES" ]]; then
    echo -e "Ignored files detected in public/ - bailing out:\n" >&2
    echo -e "$IGNORED_FILES\n" >&2
    exit 1
fi

git push

# The tag plays no role in the deployment itself: it records which commit is on the server
TAGNAME=$(date +%Y%m%d-%H%M%S)

git tag -as "$TAGNAME" -m "$TAGNAME by $(whoami)"
git push origin "refs/tags/$TAGNAME"

# Git does not track empty directories, so they are not deployed either
exec rsync --archive --compress --delete --prune-empty-dirs --itemize-changes --progress \
    --chmod=u=rwX,go=rX --rsh='ssh -T' -- \
    public/ \
    phar:html/phpunit-website-f593j/phpunit-website/public/
