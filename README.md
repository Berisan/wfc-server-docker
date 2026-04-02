# wfc-server-docker

Starter pack to build and run [WiiLink WFC-Server](https://github.com/WiiLink24/wfc-server) in Docker.

> [!Note]
> This project is **not affiliated with WiiLink**.

- [Getting Started](#getting-started)
    - [Getting Wii Client CA files](#getting-wii-client-ca-files)
- [More information](#more-information)
    - [About the setup script](#about-the-setup-script)
    - [About Docker images](#about-docker-images)
- [Troubleshooting](#troubleshooting)
    - [I get error code XXXXX when trying to connect](#i-get-error-code-xxxxx-when-trying-to-connect)
    - [Using WSL](#using-wsl)

## Getting Started

This project requires the following prerequisites:

- [docker + docker-buildx-plugin](https://docs.docker.com/engine/install/) (podman with docker shim might work too)
- git
- wget
- openssl
- sed
- [Wii Client CA files (read below)](#getting-wii-client-ca-files)
- a domain name to host wfc-server under IF you want to use the gecko codes. This guide uses `example.local` as an example.
- a custom DNS Server that can rewrite the domain `*.nintendowifi.net` to point to your wfc-server's ip, IF you want to connect using the [wii-ssl-bug](https://github.com/shutterbug2000/wii-ssl-bug) or [nds-constrain't](https://github.com/KaeruTeam/nds-constraint) methods.

Then you proceed as follows:

- Clone this repository
- Copy [Wii Client CA files](#getting-wii-client-ca-files) `clientca.pem` and `clientcakey.pem` into the cloned directory.
- Run the setup script with your domain name as an environment variable: `WWFC_DOMAIN=example.local ./setup.sh`
- You can then start the server with `docker compose up` and stop it with `docker compose down`.

Use the gecko codes created in `wwfc-data/patches` in your games to connect by custom domain name.

### Getting Wii Client CA files

In order for DS games to connect without patching games, we need to create a custom Certificate using the Wii Client certificate.

These are not console-unique and can be pulled from any Wii.

You may also use Dolphin to get the certificate files:

- `Tools` > `Perform Online System Update`
- `Tools` > `Manage NAND` > `Extract Certificates From NAND`
- `File` > `Open User Folder`
    - `Wii/clientca.pem`
    - `Wii/clientcakey.pem`

## More information

### About the setup script

The setup script performs the following tasks:

- build necessary [payload files and associated game patches](https://github.com/WiiLink24/wfc-patcher-wii), allowing Wii games to connect by using your domain name when the patch is applied\*
- create an ssl certificate that will exploit the [wii-ssl-bug](https://github.com/shutterbug2000/wii-ssl-bug), allowing games using **Wii IOS36 or below** to connect by only using a custom dns server\*\*
- create an ssl certificate that will exploit the [nds-constrain't](https://github.com/KaeruTeam/nds-constraint) bug, allowing NDS games to connect by only using a custom dns server\*\*
- create a default tls certificate allowing https connection for modern browsers
- initialize the postgres [database schema](https://github.com/WiiLink24/wfc-server/blob/main/schema.sql) used by wfc-server

\* your domain should have a dns entry `*.example.local` pointing to your wfc-server's ip address

\*\* your custom dns server should rewrite the domain `*.nintendowifi.net` to point to your wfc-server's ip address

### About Docker images

This project uses three docker images:

- [docker.io/library/golang](https://hub.docker.com/_/golang) for building [wfc-server](https://github.com/WiiLink24/wfc-server)
- [docker.io/library/postgres](https://hub.docker.com/_/postgres) for storing wfc-server data (users, friend codes etc.)
- [docker.io/devkitpro/devkitppc](https://hub.docker.com/r/devkitpro/devkitppc) (see their [Dockerfiles](https://github.com/devkitPro/docker)) for building [wfc-patcher-wii](https://github.com/WiiLink24/wfc-patcher-wii)

Check the [docker/](./docker/) directory, [setup.sh](./setup.sh) script and [docker-compose.yml](./docker-compose.yml)  to see how the images are being used.

## Troubleshooting

### I get error code XXXXX when trying to connect

Consult the [WiiLink error codes](https://github.com/WiiLink24/wfc-error-api/blob/master/error_codes.json) for error code explanation.

### Using WSL

If you are using this project in WSL, it is simplest to enable [WSL2 Mirrored Networking](https://learn.microsoft.com/en-us/windows/wsl/networking#mirrored-mode-networking) mode. If you want to connect using a real device, allow incoming connections through the Windows firewall (see [Microsoft Documentation](https://learn.microsoft.com/en-us/windows/wsl/networking#mirrored-mode-networking)). **This has security implications!** You may want to host this on a server instead.

Ports are set in the [docker-compose.yml](./docker-compose.yml) and [wfc-server-config.xml](./wfc-server-config.xml) if you need a reference.