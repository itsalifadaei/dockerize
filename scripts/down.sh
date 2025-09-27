base_path=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )/../..
docker_folder="$base_path/dockerize/docker"

echo "Turning off Dockerize containers:"

docker compose -f $docker_folder/docker-compose.yml -f $docker_folder/docker-compose.master.yml -f $docker_folder/docker-compose.nginx.yml -f $docker_folder/docker-compose.netdata.yml -f $docker_folder/docker-compose.phpmyadmin.yml down
