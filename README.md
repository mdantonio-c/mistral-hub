# Mistral Meteo-Hub

## Compose locale

La configurazione locale usa `docker-compose.yml` come base e
`projects/mistral/confs/development.yml` come override. Configurare `.env`
a partire da `.env.example`, senza condividere le credenziali:

```bash
docker compose -f docker-compose.yml -f projects/mistral/confs/development.yml config --quiet
docker compose -f docker-compose.yml -f projects/mistral/confs/development.yml up -d
```

Il solo file base non pubblica porte. La configurazione locale non rappresenta
ancora un deployment gateway o standalone.

### Struttura dei deployment prevista

La topologia e l'istanza sono due scelte distinte:

| Topologia   | File Compose, nell'ordine previsto                                          |
| ----------- | --------------------------------------------------------------------------- |
| Development | `docker-compose.yml`, `confs/development.yml`                               |
| Gateway     | `docker-compose.yml`, `confs/production-common.yml`, `confs/gateway.yml`    |
| Standalone  | `docker-compose.yml`, `confs/production-common.yml`, `confs/standalone.yml` |

I percorsi `confs/` nella tabella sono relativi a `projects/mistral/`. Le
istanze preprod e production useranno file di ambiente separati per domini,
immagini, porte e dati persistenti; non saranno profili Compose. I file
`pre-production.yml` e `production.yml` restano riferimenti per la vecchia
infrastruttura standalone.

**Gateway e standalone non sono ancora implementati.** L'override comune
introduce parte della configurazione production, incluso NiFi obbligatorio,
ma gli override interrompono la risoluzione di Compose: non impostare
`METEOHUB_INCOMPLETE_DEPLOYMENT` e non usarli per avviare servizi. Anche
`bin/compose` continua a supportare esclusivamente `dev`. Prima di abilitarli
occorre migrare e validare servizi, routing, certificati e volumi esistenti.
NiFi sarà richiesto in entrambe le topologie production e opzionale in dev.

Per la futura installazione preprod da zero, `METEO_DATA_DIR` seleziona la
directory dei dati applicativi e `METEO_RESOURCE_PREFIX` distingue rete,
volumi Docker e container del database Strapi da quelli delle installazioni
esistenti. Devono essere nuovi e dedicati alla VM di prova: i volumi nominati
non vengono migrati automaticamente e un prefisso già utilizzato può far
riutilizzare dati esistenti. La configurazione comune richiede inoltre
`NIFI_CERTS_DIR` con `fullchain1.pem` e `privkey1.pem`, le credenziali NiFi e
`NIFI_WEB_PROXY_HOST`; questi valori e i segreti vanno forniti sulla VM, non
committati. Il montaggio dei certificati è di sola lettura.

Il solo isolamento dei dati non rende avviabile la topologia gateway: mancano
ancora TLS AMQP, Matomo e logging, oltre alla configurazione del bastion e alle
verifiche end-to-end. È stata iniziata la configurazione del router HTTP privato
in `projects/mistral/nginx/gateway.conf`; Swagger può utilizzare HTTP interno
con URL delle specifiche pubblico HTTPS. **Non esporre questi servizi finché
la configurazione non sarà completata e validata.** Il router presuppone che
il bastion sovrascriva `Host`, `X-Forwarded-For` e `X-Forwarded-Proto`, e che
nessun altro client possa accedere alle porte private.

Il contesto `projects/mistral/builds/proxy` contiene una copia del proxy
NGINX da adattare alle topologie production. Per costruire l'immagine, dopo
aver configurato `RAPYDO_VERSION`, `CURRENT_UID` e `CURRENT_GID` in `.env`:

```bash
docker compose build proxy
```

Con `RAPYDO_VERSION=2.4` il risultato è `meteohub/proxy:2.4`. Il servizio
`proxy` è riservato alla build e non viene avviato nel deployment dev
ordinario. La sua configurazione e il suo entrypoint originali non sono ancora
integrati né validati per gateway o standalone: non avviarlo in produzione.

NiFi è opzionale e disponibile solo nell'override development. Per avviarlo:

```bash
mkdir -p data/nifi/{conf,database_repository,flowfile_repository,content_repository,provenance_repository,state,logs,error_flowfiles,amqp_flowfiles,nfs,MER/work_dir} data/arkimet data/seasonal data/subseasonal data/MER
bin/compose --profile nifi up -d --build nifi
```

Se `METEO_DATA_DIR` è impostata, preparare invece le directory sotto quel
percorso.

La console è accessibile solo su `http://127.0.0.1:8070/nifi/` (porta
configurabile con `NIFI_DEV_PORT`): in development non usa TLS né autenticazione.
Il profilo, non `ACTIVATE_NIFI`, controlla l'inclusione del servizio. Configurare
in `.env` un `NIFI_SENSITIVE_PROPS_KEY` stabile e le variabili delle integrazioni
necessarie ai flow. Le directory montate devono essere leggibili e scrivibili
dall'UID/GID configurato; il comando avvia soltanto NiFi.
Prima di riutilizzare `data/nifi`, verificare che i flow persistenti non attivino
ingestion o connessioni esterne indesiderate. L'immagine NiFi dipende ancora da
`rapydo/backend:2.4` e la prima build può essere lunga.

## HOWTO Get started

#### Clone the project

```
$ git clone https://gitlab.hpc.cineca.it/mistral/meteo-hub.git
$ cd meteo-hub
```

### Install the controller

```
$ pip3 install --upgrade git+https://github.com/rapydo/do.git@2.4`
```

### Init & start

```
$ rapydo init
$ rapydo pull
$ rapydo build
$ rapydo start
```

First time it takes a while as it builds some docker images. Finally, you should see:

```
...
Creating mistral-frontend-1 ... done
Creating mistral-postgres-1 ... done
Creating mistral-rabbit-1   ... done
Creating mistral-redis-1  ... done
Creating mistral-backend-1  ... done
Creating mistral-celery-1   ... done
2019-05-16 15:12:44,631 [INFO    controller.app:1338] Stack started
```

In dev mode you need to start api service by hand. Open a terminal and run  
`$ rapydo shell backend "restapi launch"`

Now open your browser and type http://localhost in the address bar.  
You will find the default credentials into the `.projectrc` file.

## Execute frontend only

You can configure your instance to only execute frontend container by connecting to a
remove server for all backend services.

Edit you `.projectrc` file and add the following lines:

```
services: frontend
```

in the main section and

```
BACKEND_URL: https://remote.host.url
BACKEND_API_PORT: 443
```

in the `project_configuration>variables>env` section.

Your `.projectrc` will be something like:

```
[...]
services: frontend

project_configuration:
  variables:
    env:
      [...]
      BACKEND_URL: https://remote.host.url
      BACKEND_API_PORT: 443
```

Use `rapydo` commands as usual.

## Meteo-Hub Data Ingestion

To install the ingestor component, enabled it from your `.projectrc`:

```
ACTIVATE_NIFI: 1
```

Its task is to feed the dataset repository, taking care of preserving the integrity of
the data. Currently, it only affects the observed data from ground stations and radars.

Data from ground stations are provided in two different ways:

- made available and retrieved from an FTP Server
- directly transferred by data provider via AMQP protocol

Differently, radar data is harvested by querying a web service.

The ingestion process is coordinated by an orchestrator which channels the data into the
right pipeline and ensures that they are properly stored. This process, also called
harmonization, requires data interpretation and may involve transformations and
normalizations for quality assurance.

The ingestor component needs an operational DB. Its table structure can be created using
the provided [SQL script](https://gitlab.hpc.cineca.it/mistral/meteo-hub-ingestion/-/blob/master/nifi_db_create_script.sql)

The Nifi’s XML templates to set up the ingestion processes are available in the
dedicated [repository](https://gitlab.hpc.cineca.it/mistral/meteo-hub-ingestion)

## Meteo-Hub API

The HTTP APIs, written in Python by using the Flask framework, are used by the graphic
user interface as well as by programmatic access to the data. All the endpoints are
described as OpenAPI specifications by adopting the Swagger framework.

The API specifications are available at  
https://meteohub.mistralportal.it:7777

## Meteo-Hub CLI

A simple command line client can be used to directly interact with the API for data
request submission and for pushing data to the ingestor as well.

Source code is available [here](https://gitlab.hpc.cineca.it/mistral/meteo-hub-cli).
