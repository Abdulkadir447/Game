git merge-base --is-ancestor 087c37d HEAD || { echo 'STOP: HEAD does not contain last verified revision 087c37d; restore the current branch before working.' >&2; exit 1; }
git status --short
