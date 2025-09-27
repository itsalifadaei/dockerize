base_path=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )/../..
docker_folder="$base_path/dockerize/docker"

source $docker_folder/.env

runByUser() {
    # If project's user is the current user
    if [[ $(id -u -n) == $COMPOSE_PROJECT_NAME ]]
    then
        $1
    else
        sudo -H -u $COMPOSE_PROJECT_NAME bash -c "$1"
    fi
}
echo "Building Dockerize containers:"

services='workspace'


if [[ ($ENABLE_PHP == true) ]]
then
    services+=" php-fpm"
fi
if [[ ($ENABLE_NODE == true) ]]
then
    services+=" node"
fi
if [[ ($ENABLE_MARIADB == true) ]]
then
    services+=" mariadb"
fi
if [[ ($ENABLE_NGINX == true) ]]
then
    services+=" nginx"
fi
if [[ ($ENABLE_NETDATA == true) ]]
then
    services+=" netdata"
fi
if [[ ($ENABLE_PHPMYADMIN == true) ]]
then
    services+=" phpmyadmin"
fi
if [[ ($ENABLE_REDIS == true) ]]
then
    services+=" redis"
fi
if [[ ($ENABLE_WORKER == true) ]]
then
    services+=" php-worker"
fi
if [[ ($ENABLE_MONGODB == true) ]]
then
    services+=" mongodb"
fi

if [[ ($NGINX_MASTER == true) ]]
then
    runByUser "docker compose -f $docker_folder/docker-compose.yml -f $docker_folder/docker-compose.netdata.yml -f $docker_folder/docker-compose.master.yml build $services"
else
    runByUser "docker compose -f $docker_folder/docker-compose.yml -f $docker_folder/docker-compose.netdata.yml -f $docker_folder/docker-compose.phpmyadmin.yml -f $docker_folder/docker-compose.nginx.yml build $services"
fi

