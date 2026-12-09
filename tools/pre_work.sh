git merge-base --is-ancestor ce3e3bd HEAD || { echo 'STOP: HEAD does not contain last verified revision ce3e3bd; restore the current branch before working.' >&2; exit 1; }
git status --short
