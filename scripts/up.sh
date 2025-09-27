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

echo "Booting Dockerize containers:"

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

DOCKER_FLAGS="-f $docker_folder/docker-compose.yml -f $docker_folder/docker-compose.netdata.yml"

####### NGINX Compose Files
if [[ ($NGINX_MASTER == true) ]]
then
    DOCKER_FLAGS+=" -f $docker_folder/docker-compose.master.yml"
else
    DOCKER_FLAGS+=" -f $docker_folder/docker-compose.nginx.yml -f $docker_folder/docker-compose.phpmyadmin.yml"
fi

####### Exposing services
if [[ ($EXPOSE_NGINX == true) ]]
then
    DOCKER_FLAGS+=" -f $docker_folder/additions/compose.expose.nginx.yml"
fi

if [[ $EXPOSE_REDIS == true ]]
then
    DOCKER_FLAGS+=" -f $docker_folder/additions/compose.expose.redis.yml"
fi

if [[ $EXPOSE_MARIADB == true ]]
then
    DOCKER_FLAGS+=" -f $docker_folder/additions/compose.expose.mariadb.yml"
fi

if [[ $EXPOSE_MONGODB == true ]]
then
    DOCKER_FLAGS+=" -f $docker_folder/additions/compose.expose.mongodb.yml"
fi

if [[ $EXPOSE_NODE == true ]]
then
    DOCKER_FLAGS+=" -f $docker_folder/additions/compose.expose.node.yml"
fi

if [[ $EXPOSE_PHP_FPM == true ]]
then
    DOCKER_FLAGS+=" -f $docker_folder/additions/compose.expose.php-fpm.yml"
fi

# Starting up services normally
runByUser "docker compose $DOCKER_FLAGS up $services -d"

# Adding administration panels password
if [[ ($ENABLE_NGINX == true) ]]; then runByUser "docker compose -f $docker_folder/docker-compose.yml -f $docker_folder/docker-compose.nginx.yml -f $docker_folder/docker-compose.master.yml exec nginx htpasswd -bc /etc/apache2/.htpasswd ${ADMINISTRATION_USER} ${ADMINISTRATION_PASSWORD}"; fi
