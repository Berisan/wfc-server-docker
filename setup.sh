#!/bin/bash

SCRIPT_DIRECTORY="$(dirname "$(realpath "$0")")"
cd $SCRIPT_DIRECTORY

WWFC_DATA_DIR="$SCRIPT_DIRECTORY/wwfc-data"
POSTGRES_DIR="$SCRIPT_DIRECTORY/postgresql"

WFC_DOMAIN="nintendowifi.net"
WWFC_DOMAIN="${WWFC_DOMAIN:?Variable undefined. Please run this script with the WWFC_DOMAIN environment variable.}"

WII_SSL_BUG="$WWFC_DATA_DIR/wii-ssl-bug"
WII_SSL_BUG_KEY="$WII_SSL_BUG/naswii-key.pem"
WII_SSL_BUG_CERT="$WII_SSL_BUG/naswii-cert.der"

WII_CLIENT_CA="$SCRIPT_DIRECTORY/clientca.pem"
WII_CLIENT_CA_KEY="$SCRIPT_DIRECTORY/clientcakey.pem"

NDS_CONSTRAINT="$WWFC_DATA_DIR/nds-constraint"
NDS_CONSTRAINT_KEY="$NDS_CONSTRAINT/nas-key.pem"
NDS_CONSTRAINT_CERT="$NDS_CONSTRAINT/nas-cert.der"

DEFAULT_CERTIFICATE="$WWFC_DATA_DIR/default-certificate"
DEFAULT_CERTIFICATE_KEY="$DEFAULT_CERTIFICATE/privkey.pem"
DEFAULT_CERTIFICATE_CERT="$DEFAULT_CERTIFICATE/fullchain.pem"

function checkPrerequisites() {
    if [ ${#WWFC_DOMAIN} -gt ${#WFC_DOMAIN} ]; then
        echo "$WWFC_DOMAIN: the domain name must be shorter than $WFC_DOMAIN"
        exit 1;
    fi

    if ! command -v docker >/dev/null 2>&1; then
        echo "Cannot find docker."
        echo "Find documentation on how to install docker here: https://docs.docker.com/engine/install/"
        exit 1;
    fi

    if ! command -v openssl >/dev/null 2>&1; then
        echo "Cannot find openssl. Unable to generate certificates"
        echo "sudo apt install openssl"
        exit 1;
    fi

    if ! command -v sed >/dev/null 2>&1; then
        echo "Cannot find sed. Unable to generate certificates"
        echo "sudo apt install sed"
        exit 1;
    fi
    
    if ! command -v wget >/dev/null 2>&1; then
        echo "Cannot find wget. Unable to initialize database"
        echo "sudo apt install wget"
        exit 1;
    fi

    if [[ ! -f "$WII_CLIENT_CA" || ! -f "$WII_CLIENT_CA_KEY" ]]; then
        echo "Missing Wii Client CA: either $WII_CLIENT_CA or $WII_CLIENT_CA_KEY don't exist. Unable to generate nds-constrain't certificates"
        echo "Please consult README.md for how to retrieve the files."
        exit 1;
    fi
}

function buildPayloads() {
    if [[ -f "$WWFC_DATA_DIR/payload/private-key.pem" ]]; then
        echo "Found existing payload data. Generation will be skipped."
        echo "If you want to recreate payloads and patches, delete the $WWFC_DATA_DIR/payload directory and rerun this script."
        return
    fi
    echo "Building payload..."
    docker build \
        --build-context "wfc-patcher-wii=https://github.com/WiiLink24/wfc-patcher-wii.git" \
        --file docker/wfc-patcher-wii.Dockerfile \
        --output "type=local,dest=$WWFC_DATA_DIR" \
        --no-cache \
        --build-arg "WWFC_DOMAIN=$WWFC_DOMAIN" \
        "$SCRIPT_DIRECTORY/docker"
}

function createWiiSslBugCertificate() {
    if [[ -f "$WII_SSL_BUG_KEY" && -f "$WII_SSL_BUG_CERT" ]]; then
        echo "Found existing wii-ssl-bug certificate. Generation will be skipped."
        echo "If you want to recreate the certificate, delete the $WII_SSL_BUG directory and rerun this script."
        return
    fi
    echo "Create wii-ssl-bug certificate..."
    mkdir -p $WII_SSL_BUG
    openssl req -x509 -newkey rsa:1024 -noenc -keyout $WII_SSL_BUG_KEY -subj "/CN=naswii.nintendowifi.net" -out $WII_SSL_BUG_CERT -outform DER
    sed -e "s/\x05\x00\x03\x81\x81/\x04\x00\x03\x81\x81/g" -i $WII_SSL_BUG_CERT
}

function createNdsConstraintCertificate() {
    if [[ -f "$NDS_CONSTRAINT_KEY" && -f "$NDS_CONSTRAINT_CERT" ]]; then
        echo "Found existing nds-constraint certificate. Generation will be skipped."
        echo "If you want to recreate the certificate, delete the $NDS_CONSTRAINT directory and rerun this script."
        return
    fi
    echo "Create nds-constrain't certificate..."
    mkdir -p $NDS_CONSTRAINT
    openssl req -CA $WII_CLIENT_CA -CAkey $WII_CLIENT_CA_KEY -newkey rsa:1024 -noenc -keyout $NDS_CONSTRAINT_KEY -subj "/CN=nas.nintendowifi.net" -out $NDS_CONSTRAINT_CERT -outform DER
    cp $WII_CLIENT_CA $NDS_CONSTRAINT/nwc.der
}

function createDefaultHttpsCertificate() {
    if [[ -f "$DEFAULT_CERTIFICATE_KEY" && -f "$DEFAULT_CERTIFICATE_CERT" ]]; then
        echo "Found existing default-certificate. Generation will be skipped."
        echo "If you want to recreate the certificate, delete the $DEFAULT_CERTIFICATE directory and rerun this script."
        return
    fi
    echo "Create default https certificate..."
    mkdir -p $DEFAULT_CERTIFICATE
    openssl req -x509 -newkey rsa:4096 -noenc -keyout $DEFAULT_CERTIFICATE_KEY -subj "/CN=wfc-server-default-cert" -addext "subjectAltName = DNS:$WWFC_DOMAIN" -out $DEFAULT_CERTIFICATE_CERT
}

function seedDatabase() {
    if [ -d "$POSTGRES_DIR" ]; then
        echo "Found existing postgresql directory. Initialization will be skipped."
        echo "If you want to recreate the database, delete the $POSTGRES_DIR directory (likely requires root) and rerun this script."
        return
    fi
    echo
    echo "Download and initialize schema..."
    wget -q --show-progress https://raw.githubusercontent.com/WiiLink24/wfc-server/refs/heads/main/schema.sql
    docker run \
        --rm \
        -v "./schema.sql:/docker-entrypoint-initdb.d/schema.sql" \
        -v "./postgresql:/var/lib/postgresql" \
        -e "POSTGRES_USER=wiilink" \
        -e "POSTGRES_PASSWORD=wwfc" \
        -e "POSTGRES_DB=wwfc" \
        postgres:18 \
        docker-ensure-initdb.sh
    rm schema.sql
}

checkPrerequisites
buildPayloads
createWiiSslBugCertificate
createNdsConstraintCertificate
createDefaultHttpsCertificate
seedDatabase

echo
echo "All done! Run docker compose up now"
echo

