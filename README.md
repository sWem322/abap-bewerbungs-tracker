# Bewerbungs-Tracker

A job application tracker with business rules in ABAP and a Fiori elements user interface.
It runs on a normal PC with Node.js, without an SAP system.

[Deutsche Version](README.de.md) · [Try it](#try-it-in-two-minutes) · [Architecture](#architecture) · [Tests](#tests)

![List of applications with coloured statuses](docs/screenshots/list.jpg)

## Project status

This is a working prototype, not a finished RAP application. The rules are real ABAP, the backend is simulated.

| Part | Status |
| --- | --- |
| Status model, input checks and messages in ABAP | Done, with 57 ABAP Unit tests |
| Fiori elements app with OData V4 metadata and annotations | Done, written by hand |
| Backend with drafts, numbering and storage | Simulated by a local mock service |
| Tables, CDS views, RAP business object, authorizations | Planned |
| Activation and ATC check in an SAP system | Not done yet |

## Features

- Applications, interviews and companies in one place
- A fixed path from draft to offer or rejection
- Buttons are active only if the current status allows the action
- Errors appear directly at the field, with texts from an ABAP message class
- Unfinished input is kept as a draft

| Application | Invitation dialog |
| --- | --- |
| ![Application page with status and actions](docs/screenshots/application.jpg) | ![Dialog with date, time, type and interviewer](docs/screenshots/invite.jpg) |

| Missing job title | Offer without a positive interview |
| --- | --- |
| ![Error message at the empty field](docs/screenshots/validation.jpg) | ![Error message for an offer that is too early](docs/screenshots/offer-too-early.jpg) |

All companies, contacts and applications are fictional. The user interface is in German.

## Try it in two minutes

You need [Node.js](https://nodejs.org) 24, Git and an internet connection, because SAPUI5 is loaded from the SAP website.

```
npm ci
npm start
```

The app opens at `http://localhost:8080/index.html`.

1. Choose **Anlegen**, select a company, leave **Stelle** empty and save. The field turns red.
2. Enter a job title, save and choose **Bewerben**. A date in the future is rejected.
3. Choose **Einladen**, enter a date and a type, then choose **Angebot**. The offer is refused because no interview was positive.
4. Choose **Bearbeiten**, set the interview result to **Positiv** and save. Now **Angebot** works and the application is locked.

Changes are lost when the server stops.

## Architecture

```mermaid
flowchart TB
    UI["Fiori elements app"] -->|OData V4| MOCK["Local mock service (Node.js)"]
    MOCK --> STATUS["ZCL_YM_APPL_STATUS<br/>status model"]
    MOCK --> RULES["ZCL_YM_APPL_RULES<br/>input checks"]
    MOCK --> MSG["ZYM_BEWERBUNG<br/>message texts"]
```

The [abaplint transpiler](https://github.com/abaplint/transpiler) converts the ABAP classes to JavaScript.
The mock service calls these classes, so the status rules and input checks are not written a second time.
In an SAP system, a RAP business object is planned to replace the mock service and to call the same classes.

| Folder | Content |
| --- | --- |
| `src` | ABAP classes, unit tests and messages in abapGit format |
| `app/webapp` | Fiori elements app, metadata, annotations and demo data |
| `app/server` | Connection between the mock service and the ABAP classes |
| `app/test` | Tests of the service |
| `docs` | Screenshots and [changes to the specification](docs/model-changes.md) |

## Business rules

```mermaid
stateDiagram-v2
    state "Entwurf (D)" as D
    state "Beworben (S)" as S
    state "Eingeladen (I)" as I
    state "Angebot (O)" as O
    state "Abgesagt (R)" as R
    state "Nicht weiterverfolgt (W)" as W
    [*] --> D
    D --> S: submit
    D --> W: withdraw
    S --> I: invite
    S --> R: reject
    S --> W: withdraw
    I --> I: invite
    I --> O: offer
    I --> R: reject
    I --> W: withdraw
    O --> [*]
    R --> [*]
    W --> [*]
```

- Company and job title are mandatory.
- The application date can be entered later, but must not be in the future.
- An interview needs a date and a type and cannot take place before the application.
- An interview date in the past only causes a warning.
- An offer needs at least one positive interview.
- Only drafts can be deleted. Applications with a final status can no longer be changed.

## A look at the ABAP code

All transitions are in one table. If an action is not in it, the class raises an exception:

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

| Decision | Reason |
| --- | --- |
| One class for all transitions | Buttons and actions always follow the same rules |
| No database access and no system date in the rules | Every rule can be tested with fixed dates |
| Own exception class | The caller learns which action failed in which status |
| Texts in a message class | Messages are not in the code and can be translated |
| Checks in the service as well as in the user interface | A direct request cannot bypass a disabled button |

## Tests

```
npm test
```

| Check | Scope |
| --- | --- |
| abaplint | Static code analysis for the language version ABAP Cloud |
| ABAP Unit | 57 tests for the status model and the input checks |
| Service tests | 13 tests, including the complete way from draft to offer |

A [GitHub Actions workflow](.github/workflows/test.yml) runs the same command for every push to `main` and every pull request.

## Lessons learned

- Business rules in separate classes can be tested early, even without an SAP system.
- A mandatory field in the user interface is only a mark. The service has to check it as well.
- A disabled button does not protect the data. The service has to reject the request too.

## Next steps

1. Tables, CDS views and a RAP business object with draft
2. Authorizations and a page to maintain companies
3. OData V4 service in an SAP system instead of the mock service

## Author and license

Yehor Miller · [MIT License](LICENSE)
