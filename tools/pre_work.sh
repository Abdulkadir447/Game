git merge-base --is-ancestor 9c74199 HEAD || { echo 'STOP: HEAD does not contain last verified revision 9c74199; restore the current branch before working.' >&2; exit 1; }
git status --short
