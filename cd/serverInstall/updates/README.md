# Aktualizacje bazy danych Plansoft.org

## Instalacja u klienta (automatycznie)

Uruchom `cd/serverInstall/UpdateDatabase.bat` (na serwerze bazy danych albo na komputerze z SQL*Plus).
Program:

1. pyta o adres bazy (domyślnie `localhost:1521/XEPDB1`) i hasło użytkownika PLANNER, a jeśli skrypt tego
   wymaga – także hasło SYS (hasła nie są nigdzie zapisywane);
2. odczytuje wersję bazy (`select * from system_parameters where name like 'VERSION%' order by name desc`);
3. pobiera z GitHub skrypty nowsze niż wersja bazy oraz wszystkie pakiety (`Packages`);
4. przed pierwszym skryptem robi kopię zapasową schematu programem `exp` – plik `planner.dmp` w folderze
   `logs\Update_<data>` (format jak `schema.dmp`; odtworzenie do pustego schematu:
   `imp PLANNER/<hasło>@<baza> FILE=planner.dmp FULL=Y`); nieudana kopia przerywa aktualizację;
5. wykonuje skrypty po kolei (według daty w nazwie pliku), a po każdym poprawnym skrypcie zapisuje jego wersję;
6. na końcu kompiluje nieprawidłowe obiekty i zgłasza te, które przestały być prawidłowe;
7. zapisuje log `logs\Update_<data>.txt` – potwierdzenie wykonania wszystkich operacji.

Błąd w skrypcie przerywa aktualizację, a wersja tego skryptu nie jest zapisywana – po usunięciu przyczyny
wystarczy uruchomić aktualizację ponownie. Błędy typu „obiekt już istnieje” (ORA-00955, ORA-01430 itp.) są tylko
ostrzeżeniami.

Opcje: `-WhatIf` (tylko podgląd), `-NoBackup` (bez kopii zapasowej `exp`), `-Source <folder updates>` (skrypty z dysku zamiast z GitHub),
`-Database`, `-Owner`, `-SqlPlus <ścieżka do sqlplus.exe>`.

Automatyczna aktualizacja obsługuje bazy od wersji ostatniego skryptu przed 2026.01 (2025.12.26). Starszą bazę
trzeba najpierw zaktualizować ręcznie.

## Zasady pisania skryptów (konieczne do automatycznej instalacji)

* Nazwa pliku: `RRRR.MM.DD.sql` (data = wersja). Pierwsze wiersze jak dotąd:
  ```
  --select * from system_parameters where name like 'VERSION%' order by name desc
  INSERT INTO system_parameters (name,value) VALUES ('VERSION RRRR.MM.DD', 'INSTALLED');
  commit;
  ```
  Wersja w `INSERT` musi być taka sama jak data w nazwie pliku.
* Tylko składnia SQL*Plus – skrypt musi dać się uruchomić w SQL*Plus bez poprawek:
  * każdy blok PL/SQL i każde `create or replace package / trigger / procedure` kończy się wierszem `/`;
  * instalacja pakietu: `@@Packages/<nazwa>.sql` (zamiast dawnego `*** install package ...`);
  * zmiany jako SYS: `CONNECT sys AS SYSDBA`, powrót do schematu: `CONNECT planner`
    (przy ręcznym uruchomieniu SQL*Plus zapyta o hasło);
  * żadnego zwykłego tekstu poza komentarzami (`--`).
* Skrypt powinien dać się uruchomić ponownie (`create or replace`, DDL z obsługą „już istnieje”).
* Znaczniki dla programu aktualizującego (dla SQL*Plus to zwykłe komentarze):
  * `--#IF_EXISTS PACKAGE <NAZWA>` – następny wiersz tylko wtedy, gdy obiekt istnieje w schemacie
    (np. pakiety USOS, które wymagają łącza do bazy USOS);
  * `--#MANUAL <tekst>` – czynność do wykonania ręcznie; trafia do logu i jest pokazywana na końcu.
* Każdy pakiet w `Packages` kończy się wierszem `/` (osobno specyfikacja i treść pakietu).
* Żaden wiersz (także w komentarzu) nie może zaczynać się od `@` – SQL*Plus uruchamia go jako skrypt
  (np. `@version` → „unable to open file version.sql”). W nagłówkach pisz `* @version`, `* @author`.
