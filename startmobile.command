#!/bin/zsh
cd "${0:A:h}" || exit 1
export PATH="$PATH:/opt/homebrew/bin:/usr/local/bin"
export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
source "$NVM_DIR/nvm.sh" --no-use || exit 1
nvm use || exit 1

echo "My RPG Hoard — scan the QR code in Expo Go. Press Control-C to stop."
echo "If Expo requests a login, run pnpm --filter mobile exec expo login from the project folder."
exec pnpm --filter mobile exec expo start --tunnel
