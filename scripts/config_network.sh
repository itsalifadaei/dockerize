base_path=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )/../..
docker_folder="$base_path/dockerize/docker"

function printTable()
{
    local -r delimiter="${1}"
    local -r data="$(removeEmptyLines "${2}")"

    if [[ "${delimiter}" != '' && "$(isEmptyString "${data}")" = 'false' ]]
    then
        local -r numberOfLines="$(wc -l <<< "${data}")"

        if [[ "${numberOfLines}" -gt '0' ]]
        then
            local table=''
            local i=1

            for ((i = 1; i <= "${numberOfLines}"; i = i + 1))
            do
                local line=''
                line="$(sed "${i}q;d" <<< "${data}")"

                local numberOfColumns='0'
                numberOfColumns="$(awk -F "${delimiter}" '{print NF}' <<< "${line}")"

                # Add Line Delimiter

                if [[ "${i}" -eq '1' ]]
                then
                    table="${table}$(printf '%s#+' "$(repeatString '#+' "${numberOfColumns}")")"
                fi

                # Add Header Or Body

                table="${table}\n"

                local j=1

                for ((j = 1; j <= "${numberOfColumns}"; j = j + 1))
                do
                    table="${table}$(printf '#| %s' "$(cut -d "${delimiter}" -f "${j}" <<< "${line}")")"
                done

                table="${table}#|\n"

                # Add Line Delimiter

                if [[ "${i}" -eq '1' ]] || [[ "${numberOfLines}" -gt '1' && "${i}" -eq "${numberOfLines}" ]]
                then
                    table="${table}$(printf '%s#+' "$(repeatString '#+' "${numberOfColumns}")")"
                fi
            done

            if [[ "$(isEmptyString "${table}")" = 'false' ]]
            then
                echo -e "${table}" | column -s '#' -t | awk '/^\+/{gsub(" ", "-", $0)}1'
            fi
        fi
    fi
}

function removeEmptyLines()
{
    local -r content="${1}"

    echo -e "${content}" | sed '/^\s*$/d'
}

function repeatString()
{
    local -r string="${1}"
    local -r numberToRepeat="${2}"

    if [[ "${string}" != '' && "${numberToRepeat}" =~ ^[1-9][0-9]*$ ]]
    then
        local -r result="$(printf "%${numberToRepeat}s")"
        echo -e "${result// /${string}}"
    fi
}

function isEmptyString()
{
    local -r string="${1}"

    if [[ "$(trimString "${string}")" = '' ]]
    then
        echo 'true' && return 0
    fi

    echo 'false' && return 1
}

function trimString()
{
    local -r string="${1}"

    sed 's,^[[:blank:]]*,,' <<< "${string}" | sed 's,[[:blank:]]*$,,'
}


printf "\nAll network ranges (ID with * is the default one):\n"

# This method will try to ping the first host in the subnet
# Would not be bullet-proof stable but will do the work :)
function isRangeAvailable() 
{
    if ping -c1 -w1 $1 >/dev/null 2>&1
    then
        printf 'Used'
    else
        printf 'Available'
    fi
}

# Update .env
function updateNetwork()
{
    declare -a arr=("NETWORK_NGINX_IP" "NETWORK_WORKSPACE_IP" "NETWORK_NODE_IP" "NETWORK_REDIS_IP" "NETWORK_MARIADB_IP" "NETWORK_MONGODB_IP" "NETWORK_PHP_WORKER_IP" "NETWORK_PHP_FPM_IP" "NETWORK_PHPMYADMIN_IP" "NETWORK_NETDATA_IP")

    sed -i "s/NETWORK_GW=.*/NETWORK_GW=$1/g" $docker_folder/.env
    sed -i "s,NETWORK_SUBNET=.*,NETWORK_SUBNET=$2,g" $docker_folder/.env

    # Set each key with propper ip
    first=$3
    for key in "${arr[@]}"
    do
        sed -i "s/$key=.*/$key=192.168.0.$first/g" $docker_folder/.env
        first=$((first + 1))
    done
}

printTable "," "$(cat << EOF
ID,Network Address,Usable Host Range,Broadcast Address,State
1*,192.168.0.16,192.168.0.17 - 192.168.0.30,192.168.0.31,$(isRangeAvailable '192.168.0.17')
2,192.168.0.32,192.168.0.33 - 192.168.0.46,192.168.0.47,$(isRangeAvailable '192.168.0.33')
3,192.168.0.48,192.168.0.49 - 192.168.0.62,192.168.0.63,$(isRangeAvailable '192.168.0.49')
4,192.168.0.64,192.168.0.65 - 192.168.0.78,192.168.0.79,$(isRangeAvailable '192.168.0.65')
5,192.168.0.80,192.168.0.81 - 192.168.0.94,192.168.0.95,$(isRangeAvailable '192.168.0.81')
6,192.168.0.96,192.168.0.97 - 192.168.0.110,192.168.0.111,$(isRangeAvailable '192.168.0.97')
7,192.168.0.112,192.168.0.113 - 192.168.0.126,192.168.0.127,$(isRangeAvailable '192.168.0.113')
8,192.168.0.128,192.168.0.129 - 192.168.0.142,192.168.0.143,$(isRangeAvailable '192.168.0.129')
9,192.168.0.144,192.168.0.145 - 192.168.0.158,192.168.0.159,$(isRangeAvailable '192.168.0.145')
10,192.168.0.160,192.168.0.161 - 192.168.0.174,192.168.0.175,$(isRangeAvailable '192.168.0.161')
11,192.168.0.176,192.168.0.177 - 192.168.0.190,192.168.0.191,$(isRangeAvailable '192.168.0.177')
12,192.168.0.192,192.168.0.193 - 192.168.0.206,192.168.0.207,$(isRangeAvailable '192.168.0.193')
13,192.168.0.208,192.168.0.209 - 192.168.0.222,192.168.0.223,$(isRangeAvailable '192.168.0.209')
14,192.168.0.224,192.168.0.225 - 192.168.0.238,192.168.0.239,$(isRangeAvailable '192.168.0.225')
15,192.168.0.240,192.168.0.241 - 192.168.0.254,192.168.0.255,$(isRangeAvailable '192.168.0.241')
EOF
)"

printf "\n"
read -p "Which ID are you going to use? [Default: 1 | Enter 0 to cancel] " SELECTED_ID

if [[ "$SELECTED_ID" == "" ]]
then
    SELECTED_ID='1'
fi

if [[ "$SELECTED_ID" == "1" ]]
then
    updateNetwork '192.168.0.17' '192.168.0.16/28' '18'
elif [[ "$SELECTED_ID" == "2" ]]
then
    updateNetwork '192.168.0.33' '192.168.0.32/28' '34'
elif [[ "$SELECTED_ID" == "3" ]]
then
    updateNetwork '192.168.0.49' '192.168.0.48/28' '50'
elif [[ "$SELECTED_ID" == "4" ]]
then
    updateNetwork '192.168.0.65' '192.168.0.64/28' '66'
elif [[ "$SELECTED_ID" == "5" ]]
then
    updateNetwork '192.168.0.81' '192.168.0.80/28' '82'
elif [[ "$SELECTED_ID" == "6" ]]
then
    updateNetwork '192.168.0.97' '192.168.0.96/28' '98'
elif [[ "$SELECTED_ID" == "7" ]]
then
    updateNetwork '192.168.0.113' '192.168.0.112/28' '114'
elif [[ "$SELECTED_ID" == "8" ]]
then
    updateNetwork '192.168.0.129' '192.168.0.128/28' '130'
elif [[ "$SELECTED_ID" == "9" ]]
then
    updateNetwork '192.168.0.145' '192.168.0.144/28' '146'
elif [[ "$SELECTED_ID" == "10" ]]
then
    updateNetwork '192.168.0.161' '192.168.0.160/28' '162'
elif [[ "$SELECTED_ID" == "11" ]]
then
    updateNetwork '192.168.0.177' '192.168.0.176/28' '178'
elif [[ "$SELECTED_ID" == "12" ]]
then
    updateNetwork '192.168.0.193' '192.168.0.192/28' '194'
elif [[ "$SELECTED_ID" == "13" ]]
then
    updateNetwork '192.168.0.209' '192.168.0.208/28' '210'
elif [[ "$SELECTED_ID" == "14" ]]
then
    updateNetwork '192.168.0.225' '192.168.0.224/28' '226'
elif [[ "$SELECTED_ID" == "15" ]]
then
    updateNetwork '192.168.0.241' '192.168.0.240/28' '242'
elif [[ "$SELECTED_ID" == "0" ]]
then
    printf "\nSkipping...\n"
else
    INVALID=true
    printf "\nSelected network is invalid! Skipping...\n"
fi

if [[ "$INVALID" != true ]]
then
    printf "\nSuccessfully updated network!\n"
fi
