# Bewerbungs-Tracker

[![Tests](https://github.com/sWem322/abap-bewerbungs-tracker/actions/workflows/test.yml/badge.svg)](https://github.com/sWem322/abap-bewerbungs-tracker/actions/workflows/test.yml)

Eine Anwendung zur Verwaltung von Bewerbungen: Geschäftsregeln in ABAP, Oberfläche mit Fiori elements.
Sie läuft mit Node.js auf einem normalen PC, ganz ohne SAP-System.

[Ausprobieren](#in-zwei-minuten-ausprobieren) · [Architektur](#architektur) · [Tests](#tests)

![Liste der Bewerbungen mit farbigem Status](docs/screenshots/list.jpg)

## Projektstand

Das Projekt ist ein lauffähiger Prototyp, keine fertige RAP-Anwendung. Die Regeln sind echtes ABAP, das Backend ist simuliert.

| Bestandteil | Stand |
| --- | --- |
| Statusmodell, Eingabeprüfungen und Meldungen in ABAP | Fertig, mit 57 ABAP-Unit-Tests |
| Fiori-elements-App mit OData-V4-Metadaten und Annotationen | Fertig, von Hand geschrieben |
| Backend mit Entwürfen, Nummernvergabe und Datenhaltung | Durch einen lokalen Mock-Service simuliert |
| Tabellen, CDS-Views, RAP-Business-Objekt, Berechtigungen | Geplant |
| Aktivierung und ATC-Prüfung in einem SAP-System | Steht noch aus |

## Funktionen

- Bewerbungen, Gespräche und Firmen an einem Ort
- Fester Ablauf vom Entwurf bis zum Angebot oder zur Absage
- Schaltflächen sind nur aktiv, wenn der aktuelle Status die Aktion erlaubt
- Fehler erscheinen direkt am Feld, die Texte stammen aus einer ABAP-Nachrichtenklasse
- Unfertige Eingaben bleiben als Entwurf erhalten

| Bewerbung | Dialog „Einladen“ |
| --- | --- |
| ![Seite einer Bewerbung mit Status und Aktionen](docs/screenshots/application.jpg) | ![Dialog mit Datum, Uhrzeit, Art und Gesprächspartner](docs/screenshots/invite.jpg) |

| Fehlende Stellenbezeichnung | Angebot ohne positives Gespräch |
| --- | --- |
| ![Fehlermeldung am leeren Feld](docs/screenshots/validation.jpg) | ![Fehlermeldung bei zu frühem Angebot](docs/screenshots/offer-too-early.jpg) |

Alle Firmen, Kontakte und Bewerbungen sind erfunden.

## In zwei Minuten ausprobieren

Benötigt werden [Node.js](https://nodejs.org) 24, Git und eine Internetverbindung, weil SAPUI5 von der SAP-Website geladen wird.

```
git clone https://github.com/sWem322/abap-bewerbungs-tracker.git
cd abap-bewerbungs-tracker
npm ci
npm start
```

Die App öffnet sich unter `http://localhost:8080/index.html`.

1. **Anlegen** wählen, eine Firma auswählen, **Stelle** leer lassen und speichern. Das Feld wird rot markiert.
2. Eine Stelle eintragen, speichern und **Bewerben** wählen. Ein Datum in der Zukunft wird abgelehnt.
3. **Einladen** wählen, Datum und Art eingeben, danach **Angebot** wählen. Das Angebot wird abgelehnt, weil noch kein Gespräch positiv war.
4. **Bearbeiten** wählen, das Ergebnis des Gesprächs auf **Positiv** setzen und speichern. Jetzt funktioniert **Angebot**, und die Bewerbung ist gesperrt.

Änderungen gehen verloren, sobald der Server beendet wird.

## Architektur

```mermaid
flowchart TB
    UI["Fiori-elements-App"] -->|OData V4| MOCK["Lokaler Mock-Service (Node.js)"]
    MOCK --> STATUS["ZCL_YM_APPL_STATUS<br/>Statusmodell"]
    MOCK --> RULES["ZCL_YM_APPL_RULES<br/>Eingabeprüfungen"]
    MOCK --> MSG["ZYM_BEWERBUNG<br/>Meldungstexte"]
```

Der [abaplint-Transpiler](https://github.com/abaplint/transpiler) übersetzt die ABAP-Klassen in JavaScript.
Der Mock-Service ruft diese Klassen auf. Statusregeln und Eingabeprüfungen sind deshalb nicht doppelt programmiert.
In einem SAP-System soll ein RAP-Business-Objekt den Mock-Service ablösen und dieselben Klassen aufrufen.

| Ordner | Inhalt |
| --- | --- |
| `src` | ABAP-Klassen, Unit-Tests und Meldungen im abapGit-Format |
| `app/webapp` | Fiori-elements-App, Metadaten, Annotationen und Beispieldaten |
| `app/server` | Verbindung zwischen Mock-Service und ABAP-Klassen |
| `app/test` | Tests des Service |
| `docs` | Screenshots und [Änderungen an der Spezifikation](docs/model-changes.md) (englisch) |

## Fachliche Regeln

```mermaid
stateDiagram-v2
    state "Entwurf (D)" as D
    state "Beworben (S)" as S
    state "Eingeladen (I)" as I
    state "Angebot (O)" as O
    state "Abgesagt (R)" as R
    state "Nicht weiterverfolgt (W)" as W
    [*] --> D
    D --> S: Bewerben
    D --> W: Nicht weiterverfolgen
    S --> I: Einladen
    S --> R: Absagen
    S --> W: Nicht weiterverfolgen
    I --> I: Einladen
    I --> O: Angebot
    I --> R: Absagen
    I --> W: Nicht weiterverfolgen
    O --> [*]
    R --> [*]
    W --> [*]
```

- Firma und Stellenbezeichnung sind Pflichtangaben.
- Das Bewerbungsdatum kann nachgetragen werden, darf aber nicht in der Zukunft liegen.
- Ein Gespräch braucht Datum und Art und kann nicht vor der Bewerbung stattfinden.
- Liegt ein Gesprächsdatum in der Vergangenheit, erscheint nur eine Warnung.
- Ein Angebot setzt mindestens ein positives Gespräch voraus.
- Nur Entwürfe lassen sich löschen. Bewerbungen mit einem Endstatus sind nicht mehr änderbar.

## Ein Blick in den ABAP-Code

Alle Übergänge stehen in einer Tabelle. Fehlt dort eine Aktion, löst die Klasse eine Ausnahme aus:

```abap
METHOD get_next_status.
  READ TABLE transitions INTO DATA(transition)
    WITH TABLE KEY status = status
                   action = action.
  IF sy-subrc <> 0.
    RAISE EXCEPTION NEW zcx_ym_invalid_transition( status = status
                                                   action = action ).
  ENDIF.
  result = transition-next_status.
ENDMETHOD.
```

| Entscheidung | Grund |
| --- | --- |
| Eine Klasse für alle Übergänge | Schaltflächen und Aktionen folgen immer denselben Regeln |
| Kein Datenbankzugriff und kein Systemdatum in den Regeln | Jede Regel lässt sich mit festen Datumswerten testen |
| Eigene Ausnahmeklasse | Der Aufrufer erfährt, welche Aktion in welchem Status gescheitert ist |
| Texte in einer Nachrichtenklasse | Meldungen stehen nicht im Code und sind übersetzbar |
| Prüfungen im Service und in der Oberfläche | Eine direkte Anfrage kann eine gesperrte Schaltfläche nicht umgehen |

## Tests

```
npm test
```

| Prüfung | Umfang |
| --- | --- |
| abaplint | Statische Codeanalyse für die Sprachversion ABAP Cloud |
| ABAP Unit | 57 Tests für Statusmodell und Eingabeprüfungen |
| Service-Tests | 13 Tests, darunter der vollständige Weg vom Entwurf bis zum Angebot |

Ein [GitHub-Actions-Workflow](.github/workflows/test.yml) führt denselben Befehl bei jedem Push auf `main` und bei jedem Pull Request aus.

## Erkenntnisse

- Geschäftsregeln in eigenen Klassen lassen sich früh testen, auch ohne SAP-System.
- Ein Pflichtfeld ist in der Oberfläche nur eine Markierung. Auch der Service muss es prüfen.
- Eine gesperrte Schaltfläche schützt die Daten nicht. Auch der Service muss die Anfrage ablehnen.

## Nächste Schritte

1. Tabellen, CDS-Views und ein RAP-Business-Objekt mit Draft
2. Berechtigungen und eine Seite zur Pflege von Firmen
3. OData-V4-Service in einem SAP-System statt des Mock-Service

## Autor und Lizenz

Yehor Miller · [MIT-Lizenz](LICENSE)
