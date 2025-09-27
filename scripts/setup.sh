######### VARS #########

base_path=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )/../..
docker_folder="$base_path/dockerize/docker"

########################

######### METHODS #########

tell () {
    printf "\n\n----------------------------------\n  » $1\n----------------------------------\n\n"
}

###########################

printf "This process is for the first time deployment *ONLLY* and will do the following:\n"
printf "  - Install and config docker\n"
printf "  - Config sysctl to disable IPv6\n"
printf "  - Update dockerize configurations (Users, Passwords, etc)\n"
printf "  - Create a new user for the project and update filesystem permissions\n"
printf "  - Boot docker containers if prompted\n"
read -r -p "Do you want to continue? [y/N] " response

if [[ !("$response" =~ ^([yY][eE][sS]|[yY])$) ]]
then
    tell 'Deployment cancelled.'
    exit 1
fi

if [ -x "$(command -v docker)" ]; then
    printf "Docker installation found on system, continuing...\n"
else
    printf "Docker installation has not found on this system, installing docker...\n"
    bash $docker_folder/../scripts/install.sh

    if [ $? != 0 ] 
    then
        echo 'Docker installation failed. Please try installing docker manually and run setup again!'
        exit 1
    fi
fi

bash $docker_folder/../scripts/config_docker.sh

printf "\n"
read -p "What is your main domain? (ex. example.com , without ending slash and http/https) " domain

read -p "Enter the user name that'll be created for this project? (Only [A-z] without any spaces) " user

###########################

runByUser() {
    sudo -H -u $COMPOSE_PROJECT_NAME bash -c "$1"
}

###########################

# Customizing project
tell "Setting up project"

cd $base_path

cp $docker_folder/.env.example $docker_folder/.env

# Setting the project user
sed -i "s/COMPOSE_PROJECT_NAME=.*/COMPOSE_PROJECT_NAME=$user/g" $docker_folder/.env

cp $docker_folder/nginx/webserver/ipblacklist.conf.example $docker_folder/nginx/webserver/ipblacklist.conf

## Services and Ports
NGINX_MASTER_MODE=false 
ENABLE_NGINX=false
NGINX_HTTP_PORT=80

read -p "Do you need Nginx? [Y/n | Default: Yes] " ENABLE_NGINX
if [[ ("$ENABLE_NGINX" =~ ^([yY][eE][sS]|[yY])$) || ("$ENABLE_NGINX" == "") ]]
then
    ENABLE_NGINX=true
    sed -i "s/ENABLE_NGINX=.*/ENABLE_NGINX=true/g" $docker_folder/.env

    read -p "Enter HTTP port of Nginx? [80] " port
    if [[ !("$port" == "") ]]
    then
        sed -i "s/NGINX_HOST_HTTP_PORT=.*/NGINX_HOST_HTTP_PORT=$port/g" $docker_folder/.env
        NGINX_HTTP_PORT=$port
    fi

    read -p "Enter HTTPS port of Nginx? [443] " port
    if [[ !("$port" == "") ]]
    then
        sed -i "s/NGINX_HOST_HTTPS_PORT=.*/NGINX_HOST_HTTPS_PORT=$port/g" $docker_folder/.env
        NGINX_HTTPS_PORT=$port
    fi

    read -p "Do you want to expose Nginx to the world? (be avilable from internet) [Y/n | Default: Yes] " expose
    if [[ ! ("$expose" =~ ^([yY][eE][sS]|[yY])$) && ! ("$expose" == "") ]]
    then
        sed -i "s/EXPOSE_NGINX=.*/EXPOSE_NGINX=false/g" $docker_folder/.env
    fi

    printf "\nWhat is Nginx Master Mode?\n"
    printf "If this is enabled, this dockerize will only have a single\n"
    printf "NGINX service/container running and will act as a reverse proxy\n"
    printf "central webserver (to access different dockerize/non-dockerize web projects)\n"
    printf "NOTE: Disable if you don't know what this is!\n"
    read -p "Do you want to run nginx as master mode? [y/N | Default: No] " master_mode
    if [[ ("$master_mode" =~ ^([yY][eE][sS]|[yY])$) ]]
    then
        NGINX_MASTER_MODE=true
        sed -i "s/NGINX_MASTER=.*/NGINX_MASTER=true/g" $docker_folder/.env
    fi
else
    sed -i "s/ENABLE_NGINX=.*/ENABLE_NGINX=false/g" $docker_folder/.env
fi

read -p "Are you setting up a PHP app (Laravel, Symfony, ...)? [Y/n | Default: Yes] " ENABLE_PHP
if [[ ("$ENABLE_PHP" =~ ^([yY][eE][sS]|[yY])$) || ("$ENABLE_PHP" == "") ]]
then
    ENABLE_PHP=true

    sed -i "s/ENABLE_PHP=.*/ENABLE_PHP=true/g" $docker_folder/.env

    read -p "Enter PHP-FPM port? [9000] " port
    if [[ !("$port" == "") ]]
    then
        sed -i "s/NGINX_PHP_UPSTREAM_PORT=.*/NGINX_PHP_UPSTREAM_PORT=$port/g" $docker_folder/.env
    fi

    read -p "Do you want to expose PHP-FPM to the world? (be avilable from internet) [y/N | Default: No] " expose
    if [[ "$expose" =~ ^([yY][eE][sS]|[yY])$ ]]
    then
        sed -i "s/EXPOSE_PHP_FPM=.*/EXPOSE_PHP_FPM=true/g" $docker_folder/.env

        read -p "Enter PHP-FPM host port? [9000] " port
        if [[ !("$port" == "") ]]
        then
            sed -i "s/PHP_FPM_HOST_PORT=.*/PHP_FPM_HOST_PORT=$port/g" $docker_folder/.env
        fi
    fi
else
    ENABLE_PHP=false
    sed -i "s/ENABLE_PHP=.*/ENABLE_PHP=false/g" $docker_folder/.env
fi

ENABLE_NODE=false
if [ "$ENABLE_PHP" == false ]
then
    read -p "Are you setting up a node app (Express, React, ...)? [Y/n | Default: Yes] " ENABLE_NODE
    if [[ ("$ENABLE_NODE" =~ ^([yY][eE][sS]|[yY])$) || ("$ENABLE_NODE" == "") ]]
    then
        ENABLE_NODE=true
        sed -i "s/ENABLE_NODE=.*/ENABLE_NODE=true/g" $docker_folder/.env

        printf "\nPlease note that Dockerize will assume you're running your app on port 80 and you'd use nginx reverse proxy to open your app.\nYou can use other ports by modifying nginx config manually.\n"
        read -p "How can we start your project? (Located at docker/node/entrypoint.sh) [Default: 'node /var/www/app.js'] " command
        if [[ !("$command" == "") ]]
        then
            echo $command > $docker_folder/node/entrypoint.sh
        else
            echo "node /var/www/app.js" > $docker_folder/node/entrypoint.sh
        fi

        read -p "Do you want to expose Node to the world? (be avilable from internet) [y/N | Default: No] " expose
        if [[ "$expose" =~ ^([yY][eE][sS]|[yY])$ ]]
        then
            sed -i "s/EXPOSE_NODE=.*/EXPOSE_NODE=true/g" $docker_folder/.env

            read -p "Enter Node host port? [80] " port
            if [[ !("$port" == "") ]]
            then
                sed -i "s/NODE_HOST_PORT=.*/NODE_HOST_PORT=$port/g" $docker_folder/.env
            fi
        fi
    else
        sed -i "s/ENABLE_NODE=.*/ENABLE_NODE=false/g" $docker_folder/.env
    fi
fi

ENABLE_NETDATA=false
read -p "Do you need NetData? [Y/n | Default: Yes] " ENABLE_NETDATA
if [[ ("$ENABLE_NETDATA" =~ ^([yY][eE][sS]|[yY])$) || ("$ENABLE_NETDATA" == "") ]]
then
    ENABLE_NETDATA=true
    sed -i "s/ENABLE_NETDATA=.*/ENABLE_NETDATA=true/g" $docker_folder/.env

    read -p "Enter NetData port? [19999] " port
    if [[ !("$port" == "") ]]
    then
        sed -i "s/NETDATA_PORT=.*/NETDATA_PORT=$port/g" $docker_folder/.env
        sed -i "s/19999/$port/g" $docker_folder/nginx/includes/netdata-upstream
    fi

    read -p "Do you want to expose NetData to the world? (be avilable from internet) [y/N | Default: No] " expose
    if [[ "$expose" =~ ^([yY][eE][sS]|[yY])$ ]]
    then
        sed -i "s/EXPOSE_NETDATA=.*/EXPOSE_NETDATA=true/g" $docker_folder/.env

        read -p "Enter NetData host port? [19999] " port
        if [[ !("$port" == "") ]]
        then
            sed -i "s/NETDATA_HOST_PORT=.*/NETDATA_HOST_PORT=$port/g" $docker_folder/.env
        fi
    fi
else
    ENABLE_NETDATA=false
    sed -i "s/ENABLE_NETDATA=.*/ENABLE_NETDATA=false/g" $docker_folder/.env
fi

MARIADB_PORT=3306
read -p "Do you need MariaDB? [Y/n | Default: Yes] " ENABLE_MARIADB
if [[ ("$ENABLE_MARIADB" =~ ^([yY][eE][sS]|[yY])$) || ("$ENABLE_MARIADB" == "") ]]
then
    ENABLE_MARIADB=true

    sed -i "s/ENABLE_MARIADB=.*/ENABLE_MARIADB=true/g" $docker_folder/.env

    read -p "Enter MariaDB port? [3306] " port
    if [[ !("$port" == "") ]]
    then
        MARIADB_PORT=$port
        sed -i "s/MARIADB_PORT=.*/MARIADB_PORT=$port/g" $docker_folder/.env
        sed -i "s/PMA_PORT=.*/PMA_PORT=$port/g" $docker_folder/.env
        sed -i "s/3306/$port/g" $docker_folder/mariadb/my.cnf
    fi

    read -p "Do you want to expose MariaDB to the world? (be avilable from internet) [y/N | Default: No] " expose
    if [[ "$expose" =~ ^([yY][eE][sS]|[yY])$ ]]
    then
        sed -i "s/EXPOSE_MARIADB=.*/EXPOSE_MARIADB=true/g" $docker_folder/.env

        read -p "Enter MariaDB host port? [3306] " port
        if [[ !("$port" == "") ]]
        then
            sed -i "s/MARIADB_HOST_PORT=.*/MARIADB_HOST_PORT=$port/g" $docker_folder/.env
        fi
    fi
else
    ENABLE_MARIADB=false
    sed -i "s/ENABLE_MARIADB=.*/ENABLE_MARIADB=false/g" $docker_folder/.env
    sed -i "s/ENABLE_PHPMYADMIN=.*/ENABLE_PHPMYADMIN=false/g" $docker_folder/.env
fi

ENABLE_PHPMYADMIN=false
read -p "Do you need phpMyAdmin? [Y/n | Default: Yes] " ENABLE_PHPMYADMIN
if [[ ("$ENABLE_PHPMYADMIN" =~ ^([yY][eE][sS]|[yY])$) || ("$ENABLE_PHPMYADMIN" == "") ]]
then
    ENABLE_PHPMYADMIN=true
    sed -i "s/ENABLE_PHPMYADMIN=.*/ENABLE_PHPMYADMIN=true/g" $docker_folder/.env

    read -p "Enter phpMyAdmin port? [18888] " port
    if [[ !("$port" == "") ]]
    then
        sed -i "s/PMA_APACHE_PORT=.*/PMA_APACHE_PORT=$port/g" $docker_folder/.env
    fi

    read -p "Do you want to expose phpMyAdmin to the world? (be avilable from internet) [y/N | Default: No] " expose
    if [[ "$expose" =~ ^([yY][eE][sS]|[yY])$ ]]
    then
        sed -i "s/EXPOSE_PHPMYADMIN=.*/EXPOSE_PHPMYADMIN=true/g" $docker_folder/.env

        read -p "Enter phpMyAdmin host port? [8080] " port
        if [[ !("$port" == "") ]]
        then
            sed -i "s/PHPMYADMIN_HOST_PORT=.*/PHPMYADMIN_HOST_PORT=$port/g" $docker_folder/.env
        fi
    fi
else
    ENABLE_PHPMYADMIN=false
    sed -i "s/ENABLE_PHPMYADMIN=.*/ENABLE_PHPMYADMIN=false/g" $docker_folder/.env
fi


REDIS_PORT=6379
read -p "Do you need Redis? [Y/n | Default: No] " ENABLE_REDIS
if [[ ("$ENABLE_REDIS" =~ ^([yY][eE][sS]|[yY])$) ]]
then
    ENABLE_REDIS=true
    sed -i "s/ENABLE_REDIS=.*/ENABLE_REDIS=true/g" $docker_folder/.env

    read -p "Enter Redis port? [6379] " port
    if [[ !("$port" == "") ]]
    then
        REDIS_PORT=$port
        sed -i "s/REDIS_PORT=.*/REDIS_PORT=$port/g" $docker_folder/.env
        sed -i "s/6379/$port/g" $docker_folder/redis/redis.conf
    fi

    read -p "Do you want to expose Redis to the world? (be avilable from internet) [y/N | Default: No] " expose
    if [[ "$expose" =~ ^([yY][eE][sS]|[yY])$ ]]
    then
        sed -i "s/EXPOSE_REDIS=.*/EXPOSE_REDIS=true/g" $docker_folder/.env

        read -p "Enter Redis host port? [6379] " port
        if [[ !("$port" == "") ]]
        then
            sed -i "s/REDIS_HOST_PORT=.*/REDIS_HOST_PORT=$port/g" $docker_folder/.env
        fi
    fi
else
    ENABLE_REDIS=false
fi

read -p "Do you need MongoDB? [Y/n | Default: No] " ENABLE_MONGODB
if [[ ("$ENABLE_MONGODB" =~ ^([yY][eE][sS]|[yY])$) ]]
then
    sed -i "s/ENABLE_MONGODB=.*/ENABLE_MONGODB=true/g" $docker_folder/.env

    read -p "Enter MongoDB port? [27017] " port
    if [[ !("$port" == "") ]]
    then
        sed -i "s/MONGODB_PORT=.*/MONGODB_PORT=$port/g" $docker_folder/.env
    fi

    read -p "Do you want to expose MongoDB to the world? (be avilable from internet) [y/N | Default: No] " expose
    if [[ "$expose" =~ ^([yY][eE][sS]|[yY])$ ]]
    then
        sed -i "s/EXPOSE_MONGODB=.*/EXPOSE_MONGODB=true/g" $docker_folder/.env

        read -p "Enter MONGODB host port? [27017] " port
        if [[ !("$port" == "") ]]
        then
            sed -i "s/MONGODB_HOST_PORT=.*/MONGODB_HOST_PORT=$port/g" $docker_folder/.env
        fi
    fi
fi

if [ "$ENABLE_PHP" == true ]
then
    read -p "Do you need PHP Worker? [Y/n | Default: No] " ENABLE_WORKER
    if [[ ("$ENABLE_WORKER" =~ ^([yY][eE][sS]|[yY])$) ]]
    then
        sed -i "s/ENABLE_WORKER=.*/ENABLE_WORKER=true/g" $docker_folder/.env
    fi

    read -p "Are you setting up a laravel app? [Y/n | Default: No] " ENABLE_LARAVEL
    if [[ ("$ENABLE_LARAVEL" =~ ^([yY][eE][sS]|[yY])$) ]]
    then
        ENABLE_LARAVEL=true
    else
        ENABLE_LARAVEL=false
    fi
fi

if [[ $ENABLE_NETDATA == true || $ENABLE_PHPMYADMIN == true ]]
then
    read -p "What is your admin domain/ip address (Used for phpMyAdmin & NetData)? " ADMIN_DOMAIN
fi

# Setting up permissions and user
if [ "$DOCKERIZE_DEBUG" != true ]
then
    if ! id $user &>/dev/null; then
        sudo useradd -m -s /bin/bash $user
    fi

    sudo usermod -aG docker $user
    uid=$(id -u $user)
    gid=$(id -g $user)
    sudo chown -R $user:$user $base_path
    
    if [ "$ENABLE_LARAVEL" == true ]
    then
        sudo find $base_path -type f -exec chmod 644 {} \;
        sudo find $base_path -type d -exec chmod 755 {} \;
        sudo chgrp -R $user $base_path/storage $base_path/bootstrap/cache
        sudo chmod -R ug+rwx $base_path/storage $base_path/bootstrap/cache
    fi
fi

# Generating passwords
phpmyadmin_path=$(openssl rand -hex 20)
netdata_path=$(openssl rand -hex 20)
mariadb_password=$(openssl rand -hex 16)
mariadb_root_password=$(openssl rand -hex 16)
redis_password=$(openssl rand -hex 16)
admin_password=$(openssl rand -hex 16)

# Updating Docker .ENV
sed -i "s/ADMINISTRATION_PASSWORD=.*/ADMINISTRATION_PASSWORD=$admin_password/g" $docker_folder/.env

sed -i "s/ADMINISTRATION_PASSWORD=.*/ADMINISTRATION_PASSWORD=$admin_password/g" $docker_folder/.env

sed -i "s/PHPMYADMIN_URI=.*/PHPMYADMIN_URI=http:\/\/$ADMIN_DOMAIN\/MySQL-$phpmyadmin_path/g" $docker_folder/.env

sed -i "s/REDIS_PASSWORD=.*/REDIS_PASSWORD=$redis_password/g" $docker_folder/.env

sed -i "s/MARIADB_PASSWORD=.*/MARIADB_PASSWORD=$mariadb_password/g" $docker_folder/.env

sed -i "s/MARIADB_ROOT_PASSWORD=.*/MARIADB_ROOT_PASSWORD=$mariadb_root_password/g" $docker_folder/.env

sed -i "s/PMA_PASSWORD=.*/PMA_PASSWORD=$mariadb_password/g" $docker_folder/.env

sed -i "s/PMA_ROOT_PASSWORD=.*/PMA_ROOT_PASSWORD=$mariadb_root_password/g" $docker_folder/.env

sed -i "s/PHP_FPM_PUID=.*/PHP_FPM_PUID=$uid/g" $docker_folder/.env
sed -i "s/PHP_FPM_PGID=.*/PHP_FPM_PGID=$gid/g" $docker_folder/.env

sed -i "s/PHP_WORKER_PUID=.*/PHP_WORKER_PUID=$uid/g" $docker_folder/.env
sed -i "s/PHP_WORKER_PGID=.*/PHP_WORKER_PGID=$gid/g" $docker_folder/.env

sed -i "s/WORKSPACE_PUID=.*/WORKSPACE_PUID=$uid/g" $docker_folder/.env
sed -i "s/WORKSPACE_PGID=.*/WORKSPACE_PGID=$gid/g" $docker_folder/.env

sed -i "s/NODE_PUID=.*/NODE_PUID=$uid/g" $docker_folder/.env
sed -i "s/NODE_PGID=.*/NODE_PGID=$gid/g" $docker_folder/.env

# Loading updated envs
source $docker_folder/.env

# Doing the network stuff
if ping -c1 -w1 $NETWORK_GW >/dev/null 2>&1
then
    printf "\nWARNING: Current network subnet is being used by another process. Go ahead and change your network structure to prevent errors.\n"
fi

printf "\nCurrent network structure:\n"
printf "  - Subnet: $NETWORK_SUBNET\n"
printf "  - Gateway: $NETWORK_GW\n"
read -p "Do you want to change it? [y/N | Default: No] " CONFIG_NETWORK
if [[ ("$CONFIG_NETWORK" =~ ^([yY][eE][sS]|[yY])$) ]]
then
    bash $docker_folder/../scripts/config_network.sh
fi

read -p "Do you want to change docker limits? [y/N | Default: No] " CONFIG_LIMITS
if [[ ("$CONFIG_LIMITS" =~ ^([yY][eE][sS]|[yY])$) ]]
then
    bash $docker_folder/../scripts/config_limits.sh
fi

# Loading updated envs
source $docker_folder/.env

function readFile()
{
    echo "$(<$1 sed 's:[\/&]:\\&:g;$!s/$/\\/')"
}

# Setting up NGINX
if [ "$ENABLE_NGINX" == true ]
then
    cp $docker_folder/nginx/templates/base.conf $docker_folder/nginx/sites/$user.conf

    # Setting up base server block if its not a master
    if [[ $NGINX_MASTER_MODE == false ]]
    then
        if [ "$ENABLE_PHP" == true ]
        then
            BLOCK=$(readFile $docker_folder/nginx/templates/blocks/php.conf)
        elif [ "$ENABLE_NODE" == true ]
        then
            BLOCK=$(readFile $docker_folder/nginx/templates/blocks/node.conf)
        else
            BLOCK=$(readFile $docker_folder/nginx/templates/blocks/standalone.conf)
        fi

        sed -i "s/#MAINBLOCK#/$BLOCK/g" $docker_folder/nginx/sites/$user.conf

        sed -i "s#SERVER_DOMAIN#$domain#g" $docker_folder/nginx/sites/$user.conf

        sed -i "s/NGINX_PORT/$NGINX_HTTP_PORT/g" $docker_folder/nginx/sites/$user.conf

        sed -i "s/NODE_IP/$NETWORK_NODE_IP/g" $docker_folder/nginx/sites/$user.conf
    fi

    # Adding admin panels block
    if [[ $ENABLE_NETDATA == true || $ENABLE_PHPMYADMIN == true ]]
    then
        BLOCK=$(readFile $docker_folder/nginx/templates/blocks/panels.conf)
        sed -i "s/#ADMINPANELS_BLOCK#/$BLOCK/g" $docker_folder/nginx/sites/$user.conf
        sed -i "s/ADMIN_DOMAIN/$ADMIN_DOMAIN/g" $docker_folder/nginx/sites/$user.conf

        if [[ $ENABLE_NETDATA == true ]]
        then
            BLOCK=$(readFile $docker_folder/nginx/templates/blocks/netdata.conf)
            UPSTREAM=$(readFile $docker_folder/nginx/templates/netdata-upstream.conf)
            sed -i "s/#NETDATA_BLOCK#/$BLOCK/g" $docker_folder/nginx/sites/$user.conf
            sed -i "s/NETDATA_PATH/$netdata_path/g" $docker_folder/nginx/sites/$user.conf
            sed -i "s/#NETDATA_UPSTREAM#/$UPSTREAM/g" $docker_folder/nginx/sites/$user.conf
            sed -i "s/NETDATA_IP:NETDATA_PORT/$NETWORK_NETDATA_IP:$NETDATA_PORT/g" $docker_folder/nginx/sites/$user.conf
        fi

        if [[ $ENABLE_PHPMYADMIN == true ]]
        then
            BLOCK=$(readFile $docker_folder/nginx/templates/blocks/phpmyadmin.conf)
            UPSTREAM=$(readFile $docker_folder/nginx/templates/phpmyadmin-upstream.conf)
            sed -i "s/#PHPMYADMIN_BLOCK#/$BLOCK/g" $docker_folder/nginx/sites/$user.conf
            sed -i "s/PHPMYADMIN_PATH/$phpmyadmin_path/g" $docker_folder/nginx/sites/$user.conf
            sed -i "s/#PHPMYADMIN_UPSTREAM#/$UPSTREAM/g" $docker_folder/nginx/sites/$user.conf

            if [[ $NGINX_MASTER_MODE == true ]]
            then
                sed -i "s/PHPMYADMIN_IP:PHPMYADMIN_PORT/127.0.0.1:$PMA_APACHE_PORT/g" $docker_folder/nginx/sites/$user.conf
            else
                sed -i "s/PHPMYADMIN_IP:PHPMYADMIN_PORT/$NETWORK_PHPMYADMIN_IP:$PMA_APACHE_PORT/g" $docker_folder/nginx/sites/$user.conf
            fi
        fi
    fi

    #   
    # If we're running on master mode
    #
    if [[ $NGINX_MASTER_MODE == true ]]
    then
        # Doing the further master setup
        bash $docker_folder/../scripts/config_master_nginx.sh
        sed -i "s/NGINX_PHP_UPSTREAM_CONTAINER=.*/NGINX_PHP_UPSTREAM_CONTAINER=$NETWORK_PHP_FPM_IP/g" $docker_folder/.env
        sed -i "s/NGINX_PHP_UPSTREAM_PORT=.*/NGINX_PHP_UPSTREAM_PORT=$PHP_FPM_HOST_PORT/g" $docker_folder/.env
    fi
fi

if [ "$ENABLE_LARAVEL" == true ]
then
    read -p "Do you want Dockerize to config Laravel credentials in .env? [Y/n] " CONFIG_LARAVEL
    if [[ ("$CONFIG_LARAVEL" =~ ^([yY][eE][sS]|[yY])$) ]]
    then
        if [ -f $base_path/.env.example ] && [ ! -f $base_path/.env ]
        then
            cp $base_path/.env.example $base_path/.env

            sed -i "s/DB_HOST=.*/DB_HOST=mariadb/g" $base_path/.env
            sed -i "s/DB_USERNAME=.*/DB_USERNAME=site_user/g" $base_path/.env
            sed -i "s/DB_PASSWORD=.*/DB_PASSWORD=$mariadb_password/g" $base_path/.env
            sed -i "s/DB_DATABASE=.*/DB_DATABASE=site/g" $base_path/.env
            sed -i "s/DB_PORT=.*/DB_PORT=$MARIADB_PORT/g" $base_path/.env
            sed -i "s/REDIS_PASSWORD=.*/REDIS_PASSWORD=$redis_password/g" $base_path/.env
            sed -i "s/REDIS_HOST=.*/REDIS_HOST=redis/g" $base_path/.env
            sed -i "s/REDIS_PORT=.*/REDIS_PORT=$REDIS_PORT/g" $base_path/.env
            sed -i "s,APP_URL=.*,APP_URL=http://$domain,g" $base_path/.env

            # Fix .env permission (change from root)
            chown $user:$user $base_path/.env
        else
            echo "Configuring Laravel cancelled. Either .env already exists or .env.example is missing!"
        fi
    fi
fi


source $docker_folder/.env

# Sourcing for one last time
source $docker_folder/.env

# Setting up Aliases
bash $docker_folder/../scripts/set_aliases.sh

# BUILDING + BOOTING
bash $docker_folder/../scripts/build.sh
bash $docker_folder/../scripts/boot.sh

# RESULT
printf "\n\n\n-------------------------------\n\n\n"
printf "Information:\n"
printf "» Domain: $domain\n"
printf "» Admin User: SITE_ADMIN\n"
printf "» Admin Password: $admin_password\n"

if [ "$ENABLE_MARIADB" == true ]; then printf "» MariaDB User: site_user\n» MariaDB Password: $mariadb_password\n» MariaDB Root Password: $mariadb_root_password"; fi

if [ "$ENABLE_REDIS" == true ]; then printf "\n\n- Redis -\n» Password: $redis_password"; fi

if [ "$ENABLE_NETDATA" == true ]; then printf "\n\n- NetData -\n» Address: $ADMIN_DOMAIN/NetData-$netdata_path"; fi

if [ "$ENABLE_NETDATA" == true ]; then printf "\n\n- PhpMyAdmin -\n» Address: $ADMIN_DOMAIN/MySQL-$phpmyadmin_path"; fi

printf "\n\nAssigned Internal IPs:\n"

printf "» Nginx IP: $NETWORK_NGINX_IP\n"
printf "» Workspace IP: $NETWORK_WORKSPACE_IP\n"
printf "» PHP-FPM IP: $NETWORK_PHP_FPM_IP\n"
printf "» PHP-Worker IP: $NETWORK_PHP_WORKER_IP\n"
printf "» Node IP: $NETWORK_NODE_IP\n"
printf "» MariaDB IP: $NETWORK_MARIADB_IP\n"
printf "» MongoDB IP: $NETWORK_MONGODB_IP\n"
printf "» Redis IP: $NETWORK_REDIS_IP"

printf "\n\n\n-------------------------------\n"
