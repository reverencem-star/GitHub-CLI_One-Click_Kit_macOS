#!/bin/zsh
set -e
resource_dir="${0:A:h}"
exec /bin/zsh "$resource_dir/menu.sh" menu
