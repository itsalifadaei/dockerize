base_path=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )/../..
docker_folder="$base_path/dockerize/docker"

source $docker_folder/.env

declare -a arr=("WORKSPACE" "PHP_FPM" "NODE" "PHP_WORKER" "NGINX" "MONGODB" "MARIADB" "REDIS")

for key in "${arr[@]}"
do
    ram_limit_key="${key}_RAM_LIMIT"
    cpu_limit_key="${key}_CPU_LIMIT"
    
    declare -n ram_limit=$ram_limit_key
    declare -n cpu_limit=$cpu_limit_key

    read -p "What should be the Ram Limit of $key? [Current: $ram_limit] " amount
    if [[ !("$amount" == "") ]]
    then
        sed -i "s/$ram_limit_key=.*/$ram_limit_key=$amount/g" $docker_folder/.env
    fi

    read -p "What should be the Cpu Limit of $key? [Current: $cpu_limit] " amount
    if [[ !("$amount" == "") ]]
    then
        sed -i "s/$cpu_limit_key=.*/$cpu_limit_key=$amount/g" $docker_folder/.env
    fi    
done