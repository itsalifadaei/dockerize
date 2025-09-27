base_path=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )/../..
docker_folder="$base_path/dockerize/docker"

source $docker_folder/.env

printf "\n- NGINX Master Config Setup -\n"
printf "You'd need to enter all your domains and downstream ip:port/s\n"
printf "and dockerize will generate the proper nginx configurations for you\n"
COUNT=0
while true
do
    if [[ $COUNT > 0 ]]
    then
        read -p "Do you want to add another one? [Y/n | Default: Yes] " ADD_ANOTHER
        if [[ ! ("$ADD_ANOTHER" =~ ^([yY][eE][sS]|[yY])$) && ! ("$ADD_ANOTHER" == "")]]
        then
            break
        fi
    fi

    PORT=80
    printf "\n"
    read -p "Enter the domain without http/https? [Ex. site.com] " DOMAIN

    if [[ "$DOMAIN" == "" ]]; then printf "\nInvalid input! Try again..." && continue; fi

    read -p "What is the downstream Webserver IP (If using dockerize will be in dockerize/docker/.env)? [Ex. 192.168.0.5] " IP

    if [[ "$IP" == "" ]]; then printf "\nInvalid input! Try again..." && continue; fi

    read -p "What is the downstream Webserver Port? [Default: 80] " DOWNSTREAM_PORT

    if [[ "$DOWNSTREAM_PORT" != "" ]]
    then
        PORT=$DOWNSTREAM_PORT
    fi

    printf "\nAdding new block to the nginx config...\n"

    printf "$(< $docker_folder/nginx/templates/blocks/reverse.conf)" >> $docker_folder/nginx/sites/$COMPOSE_PROJECT_NAME.conf

    sed -i "s/REVERSE_BLOCK_DOMAIN/$DOMAIN/g" $docker_folder/nginx/sites/$COMPOSE_PROJECT_NAME.conf
    sed -i "s/REVERSE_BLOCK_PORT/$NGINX_HOST_HTTP_PORT/g" $docker_folder/nginx/sites/$COMPOSE_PROJECT_NAME.conf
    sed -i "s/REVERSE_IP/$IP/g" $docker_folder/nginx/sites/$COMPOSE_PROJECT_NAME.conf
    sed -i "s/REVERSE_PORT/$PORT/g" $docker_folder/nginx/sites/$COMPOSE_PROJECT_NAME.conf

    COUNT=$(($COUNT + 1))
done

printf "\nDone! NGINX Master Mode enabled successfully.\n"