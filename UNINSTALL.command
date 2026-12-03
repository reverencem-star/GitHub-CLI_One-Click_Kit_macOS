#!/bin/zsh
set -e
root="${0:A:h}"
exec /bin/zsh "$root/GitHubCLI.app/Contents/Resources/menu.sh" uninstall
