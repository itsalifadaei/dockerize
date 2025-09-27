######### VARS #########

base_path=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )/../..
docker_folder="$base_path/dockerize/docker"
debug=false

source $docker_folder/.env

if [ $? != 0 ] 
then
   echo 'Project is not correctly configured (missing docker .env file)'
   exit 1
fi


########################

######### METHODS #########

tell () {
    printf "\n\n----------------------------------\n  » $1\n----------------------------------\n\n"
}

executeDocker() {
    if [ "$debug" == false ]
    then
        sudo -H -u $COMPOSE_PROJECT_NAME bash -c "cd $docker_folder ; docker compose -f docker-compose.yml -f docker-compose.netdata.yml -f docker-compose.phpmyadmin.yml $1"
    else
        cd $docker_folder ; docker compose -f docker-compose.yml -f docker-compose.netdata.yml -f docker-compose.phpmyadmin.yml $1
    fi
}

###########################

read -r -p "Do you want to run containers? [y/N] " response

# Optional actions

if [[ ("$response" =~ ^([yY][eE][sS]|[yY])$) ]]
then
    sudo bash $docker_folder/../scripts/up.sh
    
    if [ $? != 0 ] ; then
        tell 'There was an error building docker images! If you want to try again run ./boot.sh'
        exit 1
    fi
        
    if [ "$ENABLE_PHP" == true ]
    then
        read -r -p "Do you want to install composer packages? [y/N] " response

        if [[ ("$response" =~ ^([yY][eE][sS]|[yY])$) ]]
        then
            executeDocker "exec --user dockerize --workdir $APP_CODE_PATH_CONTAINER workspace composer i"
            
            read -r -p "Do you want to generate app key (key:generate)? [y/N] " response

            if [[ ("$response" =~ ^([yY][eE][sS]|[yY])$) ]]
            then
                executeDocker "exec --user dockerize --workdir $APP_CODE_PATH_CONTAINER workspace php artisan key:generate"
                executeDocker "exec --user dockerize --workdir $APP_CODE_PATH_CONTAINER workspace php artisan optimize"
            fi

            read -r -p "Do you want to migrate project (migrate)? [y/N] " response

            if [[ ("$response" =~ ^([yY][eE][sS]|[yY])$) ]]
            then
                executeDocker "exec --user dockerize --workdir $APP_CODE_PATH_CONTAINER workspace php artisan migrate"
            fi
        else
            printf "\nSkipping migrate and key:generate commands as composer packages are not installed...\n"
        fi
    fi

    read -r -p "Do you want to install npm packages? [y/N] " response

    if [[ ("$response" =~ ^([yY][eE][sS]|[yY])$) ]]
    then
        executeDocker "exec --user dockerize --workdir $APP_CODE_PATH_CONTAINER workspace npm i"
    fi

    read -r -p "Do you want to run yarn install? [y/N] " response

    if [[ ("$response" =~ ^([yY][eE][sS]|[yY])$) ]]
    then
        executeDocker "exec --user dockerize --workdir $APP_CODE_PATH_CONTAINER workspace yarn install"
    fi

    # TODO restart NODE is enabled after yarn
fi
