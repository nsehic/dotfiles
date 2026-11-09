# The following lines were added by Docker Desktop to add commands to your PATH.
export PATH="$PATH:/Users/nermin.sehic/.docker/bin"
# End of Docker Desktop section.

# Disable greeting
set fish_greeting

if status is-interactive
    # Commands to run in interactive sessions can go here
end

# Google Cloud SDK PATH setup
if test -f "$HOME/google-cloud-sdk/path.fish.inc"
    source "$HOME/google-cloud-sdk/path.fish.inc"
end

if test -f "$HOME/google-cloud-sdk/completion.bash.inc"
  bass source "$HOME/google-cloud-sdk/completion.bash.inc"
end

set -gx EDITOR "nvim"
set -gx MANPAGER 'nvim +Man!'

set -g LDFLAGS -L/opt/homebrew/opt/openssl/lib
set -g CPPFLAGS -I/opt/homebrew/opt/openssl/include
set -gx AWS_DEFAULT_PROFILE Kogan-Developer-105834552929

function nvm
  bass source (brew --prefix nvm)/nvm.sh --no-use ';' nvm $argv
end
set -x NVM_DIR ~/.nvm
nvm use default --silent # Or a specific version you want to use by default

if test (uname -m) = "arm64"
  eval "$(/opt/homebrew/bin/brew shellenv)"
else
  eval "$(/usr/local/bin/brew shellenv)"
end

# uv
fish_add_path "$HOME/.local/bin"
fish_add_path /opt/homebrew/opt/libpq/bin
fish_add_path /opt/homebrew/opt/openssl/bin

# pycharm
fish_add_path "$HOME/Library/Application Support/JetBrains/Toolbox/scripts"

fish_add_path (go env GOPATH)/bin

# Added by LM Studio CLI (lms)
set -gx PATH $PATH /Users/nermin.sehic/.lmstudio/bin
# End of LM Studio CLI section


# The next line updates PATH for the Google Cloud SDK.
if [ -f '/Users/nermin.sehic/Developer/google-cloud-sdk/path.fish.inc' ]; . '/Users/nermin.sehic/Developer/google-cloud-sdk/path.fish.inc'; end


function aws-login
    # Parse flags and profile
    set profile ""
    set restart_containers false
    for arg in $argv
        if test "$arg" = "--restart-containers"
            set restart_containers true
        else
            set profile $arg
        end
    end
    if test -z "$profile"
        set profile default
    end

    echo "Using AWS profile: $profile"

    # Clear old credentials
    set -e AWS_ACCESS_KEY_ID
    set -e AWS_SECRET_ACCESS_KEY
    set -e AWS_SESSION_TOKEN

    # SSO login + export fresh creds
    aws sso login --profile $profile
    aws configure export-credentials --profile $profile --format env | source

    # Only run dev scripts inside the K3 directory
    if test "$PWD" = "/Users/nermin.sehic/Developer/K3"
        if test "$restart_containers" = true
            echo "Running K3 dev setup..."
            ./dev_setup.sh service_down
            ./dev_setup.sh service_up
        end
    end
end


function up
  brew update
  brew upgrade
  gcloud components update
end

function lastcommit
  git log --oneline | head -n 1
end

function clean-git-branches
  # Automatically detect the default remote branch (e.g., refs/remotes/origin/HEAD -> main)
  set -l default_branch (git remote show origin | string match -r 'HEAD branch: (.*)' | string replace -r 'HEAD branch: ' '')

  # Fallback to local 'main' or 'master' if remote HEAD detection fails
  if test -z "$default_branch"
      if git show-ref --verify --quiet refs/heads/main
          set default_branch "main"
      else if git show-ref --verify --quiet refs/heads/master
          set default_branch "master"
      else if git show-ref --verify --quiet refs/heads/develop
          set default_branch "develop"
      else
          echo "Error: Could not detect the main branch for this repository."
          return 1
      end
  end

  echo "Detected main branch: $default_branch"
  
  # Execute the cleanup sequence safely
  git checkout $default_branch
  and git fetch --prune
  
  # Gather branches marked as ': gone]'
  set -l branches (git branch -vv | string match -r '.*: gone\].*' | string replace -r '^\*?\s*' '' | awk '{print $1}')
  
  if test -n "$branches"
      echo "Deleting the following local-only branches:"
      echo $branches | tr ' ' '\n'
      git branch -D $branches
  else
      echo "No local-only branches to delete."
  end
end
