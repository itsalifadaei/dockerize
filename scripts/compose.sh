base_path=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )/../..
docker_folder="$base_path/dockerize/docker"

source $docker_folder/.env

if [[ ($NGINX_MASTER == true) ]]
then
    docker compose -f $docker_folder/docker-compose.yml -f $docker_folder/docker-compose.netdata.yml -f $docker_folder/docker-compose.master.yml $@
else
    docker compose -f $docker_folder/docker-compose.yml -f $docker_folder/docker-compose.netdata.yml -f $docker_folder/docker-compose.phpmyadmin.yml -f $docker_folder/docker-compose.nginx.yml $@
fi