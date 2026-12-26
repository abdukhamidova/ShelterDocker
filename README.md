# Konteneryzacja aplikacji Shelter przy użyciu Docker Compose
Projekt zaliczeniowy z przedmiotu **Infrastruktura Systemowa**

## 1. Architektura aplikacji
System składa się z 3 współdziałających kontenerów połączonych izolowaną siecią typu `bridge` (nazwana `shelter-net`).
![Diagram architektury aplikacji Shelter](architektura.png)

### Porty
* `8080` – port udostępniony na komputerze hoście (mapowany na port `80` kontenera `shelter-nginx`).
* `80` – wewnętrzny port kontenera `shelter-nginx`.
* `8081` – wewnętrzny port kontenera `shelter-app` (wyłącznie do komunikacji z kontenerem `shelter-nginx`).
* `5432` – wewnętrzny port kontenera `shelter-db` (wyłącznie do komunikacji z kontenerem `shelter-app`).

## 2. Opis komponentów
1. **`app`**
* `shelter-app` - obraz `shelter-app:v2` budowany z pliku `Dockerfile`.
* Aplikacja webowa Shelter użytkowa napisana w Java 17 z użyciem technologii Spring Boot, Thymeleaf i JDBC.
2. **`db`**
* `shelter-db` - obraz `postgres:16.4-alpine`
* Relacyjna baza danych PostgreSQL używana przez aplikację Shelter, przechowuje:
  - słowniki (`size`, `furtype`, `breed`)
  - rekordy psów (`dog`)
  - dane adoptujących (`adopter`)
3. **`nginx`**
* `shelter-nginx` - obraz `nginx:1.27-alpine`.
* Pełni funkcję serwera Reverse Proxy, odbiera zapytania HTTP z hosta na porcie `8080` i przekierowuje je do kontenera przez `app:8081`.
## 3. Konfiguracja
### Zmienne środowiskowe
Parametry konfiguracyjne przechowywane są w pliku `.env`
* `POSTGRES_DB` - tworzy docelową bazę danych (`shelterdb`) przy starcie kontenera.
* `POSTGRES_USER` - definiuje nazwę głównego użytkownika bazy danych.
* `POSTGRES_PASSWORD` - ustawia hasło dostępu do bazy PostgreSQL.
* `SERVER_PORT` - określa wewnętrzny port nasłuchiwania aplikacji.
* `SPRING_DATASOURCE_URL` - wskazuje aplikacji adres kontenera i nazwę bazy.
* `SPRING_DATASOURCE_USERNAME` - przekazuje login użytkownika bazy danych do warstwy JDBC.
* `SPRING_DATASOURCE_PASSWORD` - przekazuje hasło użytkownika bazy danych do warstwy JDBC.
* `NGINX_HOST_PORT` - określa port udostępniany na komputerze hosta.

### Argumenty ARG
`ARG APP_DIR=/app` w pliku `Dockerfile` - główny katalog aplikacji
* definuje katalog roboczy (`WORKDIR`)
* definiuje ścieżki kopiowania paczki `.jar`

### Volumes
* `postgres_data` (`/var/lib/postgresql/data`) - wolumin zapewniający trwałość danych bazy PostgreSQL po zatrzymaniu lub usunięciu kontenerów.
* `./baza.sql` (`/docker-entrypoint-initdb.d/baza.sql:ro`) - skrypt inicjalizacyjny (read-only) tworzący strukturę tabel i dane startowe bazy danych.
* `./nginx.conf` (`/etc/nginx/nginx.conf:ro`) - plik konfiguracyjny Reverse Proxy dla obrazu Nginx.
## 4. Uruchomienie
**Wymagania:** Docker z Docker Compose, dostęp do internetu (do pobrania obrazów bazowych oraz zależności Maven), wolny port `8080`.
1. Pobierz repozytorium (lub rozpakuj archiwum projektu).
2. Przejdź do katalogu z plikiem `docker_compose.yaml`.
3. Utwórz plik konfiguracyjny `.env` na podstawie dostarczonego szablonu:
   ```bash
   cp .env.example .env
   ```
   Opcjonalnie zmień domyślne hasła w pliku `.env` (`POSTGRES_PASSWORD` i `SPRING_DATASOURCE_PASSWORD` mają być identyczne).
4. Uruchom środowisko poleceniem:
   ```bash
   docker compose -f docker_compose.yaml up -d --build
   ```
   Obraz `shelter-app:v2` zostanie zbudowany lokalnie z kodu źródłowego za pomocą `Dockerfile`, natomiast oficjalne obrazy `postgres:16.4-alpine` oraz `nginx:1.27-alpine` zostaną pobrane z Docker Hub.
5. Sprawdź status kontenerów:
   ```bash
   docker compose -f docker_compose.yaml ps
   ```
* shelter-app powinien mieć status `Up`
* shelter-nginx powinien mieć status `Up`
* shelter-db powinien mieć status `healthy`

6. W przeglądarce otwórz adres: `http://localhost:8080`.

Zbudowany obraz aplikacji został również opublikowany na platformie Docker Hub jako `abdru/shelter-app:v2`

## 5. Trwałość danych
Dane aplikacji Shelter są przechowywane w woluminie `postgres_data`:
1. W aplikacji (adres: `http://localhost:8080`) dodaj nowego psa / zarejestruj adopcję za pomocą formularza.
2. Zatrzymaj i usuń wszystkie kontenery (zostaw wolumin!):
   ```bash
   docker compose -f docker_compose.yaml down
   ```
3. Uruchom ponownie kontenery:
   ```bash
   docker compose -f docker_compose.yaml up -d
   ```
4. Odśwież stronę z aplikacją - dodany pies / status adopcji zachowały się w systemie. 

   To potwierdza prawidłowe działanie woluminu i trwałość danych.