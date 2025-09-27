base_path=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )/../..
docker_folder="$base_path/dockerize/docker"

source $docker_folder/.env

echo "Switching to workspace bash"

docker compose -f $docker_folder/docker-compose.yml exec --user dockerize --workdir $APP_CODE_PATH_CONTAINER workspace bash
