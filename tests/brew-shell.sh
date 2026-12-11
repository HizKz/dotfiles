#!/bin/sh
set -eu
repo=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd -P)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
mkdir -p "$tmp/home/.config/zsh" "$tmp/home/.config/git" "$tmp/home/.cache"
ln -s "$repo/zsh/home-zshenv" "$tmp/home/.zshenv"
for f in zshenv zprofile zshrc; do
	ln -s "$repo/zsh/$f" "$tmp/home/.config/zsh/.$f"
done
cp "$repo/git/config" "$tmp/home/.config/git/config"
printf '[user]\n name = Test User\n email = test@example.invalid\n' >"$tmp/home/.gitconfig"
/bin/zsh -n "$repo/zsh/zshenv" "$repo/zsh/zprofile" "$repo/zsh/zshrc"
# shellcheck disable=SC2016
env -i HOME="$tmp/home" ZDOTDIR="$tmp/home/.config/zsh" TERM=dumb PATH=/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin \
	/bin/zsh -c 'source "$ZDOTDIR/.zshrc"; [[ $ZDOTDIR == "$HOME/.config/zsh" ]] && [[ $HISTFILE == "$ZDOTDIR/.zsh_history" ]] && (( $+functions[cproj] && $+functions[wproj] )) && (( ! $+GIT_CONFIG_GLOBAL )) && [[ $(git config user.email) == test@example.invalid ]] && [[ $(git config core.pager) == delta ]] && [[ $(git config --get-all user.email | wc -l | tr -d " ") == 1 ]]' </dev/null
# A shell without ZDOTDIR must discover the bootstrap in its HOME.
# shellcheck disable=SC2016
env -i HOME="$tmp/home" TERM=dumb PATH=/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin \
	/bin/zsh -c '[[ $ZDOTDIR == "$HOME/.config/zsh" ]] && (( ! $+GIT_CONFIG_GLOBAL )) && [[ $(git config core.pager) == delta ]] && [[ $(git config user.email) == test@example.invalid ]]'
# A login shell started from the old profile must prefer Brew without retaining
# the retired Nix profile.
# shellcheck disable=SC2016
env -i HOME="$tmp/home" ZDOTDIR="$tmp/home/.config/zsh" TERM=dumb \
	PATH="$tmp/home/.nix-profile/bin:/nix/store/fake/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin" \
	/bin/zsh -lc '[[ $(command -v gh) == /opt/homebrew/bin/gh ]] && [[ :$PATH: != *:"$HOME/.nix-profile/bin":* ]] && [[ :$PATH: != *:/nix/store/fake/bin:* ]]'
# Respect explicit Nix development environments rather than removing their PATH.
# shellcheck disable=SC2016
env -i HOME="$tmp/home" ZDOTDIR="$tmp/home/.config/zsh" TERM=dumb IN_NIX_SHELL=1 \
	PATH="/nix/store/fake/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin" \
	/bin/zsh -lc '[[ :$PATH: == *:/nix/store/fake/bin:* ]]'
# The private local file must be loaded after the common project functions.
printf '[[ $+functions[cproj] == 1 ]] || return 1\nexport FIXTURE_LOCAL=loaded\n' >"$tmp/home/.config/zsh/local.zsh"
# shellcheck disable=SC2016
env -i HOME="$tmp/home" ZDOTDIR="$tmp/home/.config/zsh" TERM=dumb PATH=/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin \
	/bin/zsh -c 'source "$ZDOTDIR/.zshrc"; [[ $FIXTURE_LOCAL == loaded ]]' </dev/null
printf '%s\n' 'brew shell fixture: ok'
