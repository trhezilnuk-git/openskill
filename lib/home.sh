# shellcheck shell=bash
# Sets OPENSKILL_HOME, the folder with the setup file, link records and the generated skill.
# It used to be ~/.openskill-install. Until bootstrap.sh moves it, the old folder stays the
# active one, so no script loses the link records. scripts/selection.py home() has the same rule.
NEW_OPENSKILL_HOME="$HOME/.openskill"
OLD_OPENSKILL_HOME="$HOME/.openskill-install"
if [ -z "${OPENSKILL_HOME:-}" ]; then
  OPENSKILL_HOME="$NEW_OPENSKILL_HOME"
  if [ -d "$OLD_OPENSKILL_HOME" ] && [ ! -e "$NEW_OPENSKILL_HOME/repo" ]; then
    OPENSKILL_HOME="$OLD_OPENSKILL_HOME"
  fi
fi
