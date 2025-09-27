base_path=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )/../..
docker_folder="$base_path/dockerize/docker"

source $docker_folder/.env

echo "Ensuring aliases exist..."

function ensureAlias()
{
    grep -q "$COMPOSE_PROJECT_NAME-$1" ~/.bashrc; [ $? -eq 0 ] && : || echo "alias $COMPOSE_PROJECT_NAME-$1='$2'" >> ~/.bashrc    
    grep -q "$COMPOSE_PROJECT_NAME-$1" /home/$COMPOSE_PROJECT_NAME/.bashrc; [ $? -eq 0 ] && : || echo "alias $COMPOSE_PROJECT_NAME-$1='$2'" >> /home/$COMPOSE_PROJECT_NAME/.bashrc
}

ensureAlias "workspace"     "bash $docker_folder/../scripts/workspace.sh"
ensureAlias "compose"       "bash $docker_folder/../scripts/compose.sh \$1"
ensureAlias "up"            "bash $docker_folder/../scripts/up.sh"
ensureAlias "down"          "bash $docker_folder/../scripts/down.sh"
ensureAlias "boot"          "bash $docker_folder/../scripts/boot.sh"
ensureAlias "status"        "bash $docker_folder/../scripts/status.sh"
ensureAlias "logs"          "bash $docker_folder/../scripts/compose.sh logs \$1"
ensureAlias "stop"          "bash $docker_folder/../scripts/compose.sh stop \$1"
ensureAlias "rm"            "bash $docker_folder/../scripts/compose.sh rm \$1"
ensureAlias "build"         "bash $docker_folder/../scripts/build.sh"
ensureAlias "reboot"        "$COMPOSE_PROJECT_NAME-down ; $COMPOSE_PROJECT_NAME-up"

echo "Please close your SSH terminal and open a new one for the aliases to work properly or run 'source ~/.bashrc'"
